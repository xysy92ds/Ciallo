#!/usr/bin/env bash
# Ciallo — Linux/Android build script (no Gradle).
# Usage: bash build_linux.sh [output.apk]
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$HERE/Ciallo.apk}"
SDK="${ANDROID_SDK_ROOT:-/root/android-sdk}"
JAVA_BIN="${JAVA_HOME:+$JAVA_HOME/bin/}"

# pick tools
BT="$(ls -d "$SDK"/build-tools/* 2>/dev/null | sort -V | tail -1)"
[ -n "$BT" ] || { echo "build-tools not found under $SDK"; exit 1; }
# Prefer android-34: old arm64 aapt cannot read android-36 resource tables.
PLATFORM_JAR="$SDK/platforms/android-34/android.jar"
[ -f "$PLATFORM_JAR" ] || PLATFORM_JAR="$SDK/platforms/android-36/android.jar"
[ -f "$PLATFORM_JAR" ] || { echo "android.jar not found under $SDK/platforms"; exit 1; }
# On arm64 hosts the SDK binaries are x86_64; use distro arm64 tools instead.
D8="$BT/d8"
AAPT="$(command -v aapt || true)"
ZIPALIGN="$(command -v zipalign || true)"
APKSIGNER="$(command -v apksigner || true)"
[ -n "$AAPT" ] || { echo "arm64 aapt not found (apt install aapt)"; exit 1; }
[ -n "$ZIPALIGN" ] || { echo "zipalign not found (apt install zipalign)"; exit 1; }
[ -n "$APKSIGNER" ] || { echo "apksigner not found (apt install apksigner)"; exit 1; }
KEYTOOL="${JAVA_BIN}keytool"
[ -x "$KEYTOOL" ] || KEYTOOL="keytool"

WORK="$HERE/.build"
rm -rf "$WORK"
mkdir -p "$WORK/classes" "$WORK/dex" "$WORK/assets"

# verify required assets
for f in runtime.zip rootfs.tar.gz prebuilt_astrbot.tar.gz prebuilt_koishi.tar.gz \
         prebuilt_nonebot2.tar.gz prebuilt_yunzai.tar.gz napcat/NapCat.Shell.zip; do
  [ -f "$HERE/assets/$f" ] || { echo "missing asset: $f"; exit 1; }
done
[ -d "$HERE/aibot_assets" ] || { echo "missing aibot_assets/"; exit 1; }

echo "== 1/7 javac =="
find "$HERE/src" -name '*.java' > "$WORK/sources.txt"
"${JAVA_BIN}javac" -encoding UTF-8 -source 8 -target 8 -nowarn \
  -bootclasspath "$PLATFORM_JAR" -classpath "$PLATFORM_JAR" \
  -d "$WORK/classes" @"$WORK/sources.txt"

echo "== 2/7 classes.zip + d8 =="
python3 - "$WORK/classes" "$WORK/classes.zip" <<'PYZ'
import sys, zipfile
from pathlib import Path
src=Path(sys.argv[1]); out=sys.argv[2]
with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED) as z:
    for f in sorted(src.rglob('*')):
        if f.is_file():
            z.write(f, f.relative_to(src).as_posix())
PYZ
"$D8" --lib "$PLATFORM_JAR" --min-api 23 --output "$WORK/dex" "$WORK/classes.zip"

echo "== 3/7 stage small assets =="
# Small assets go through aapt2; huge payloads are appended downstream.
cp "$HERE/assets/console.html" "$HERE/assets/setup.html" "$HERE/assets/runner.sh" "$WORK/assets/"
cp -r "$HERE/assets/themes" "$WORK/assets/"
cp "$HERE"/assets/*.manifest.json "$WORK/assets/"
cp "$HERE/assets/libshim" -r "$WORK/assets/"
cp "$HERE/assets/proot_bin" "$HERE/assets/proot_loader" "$HERE/assets/proot_loader32" "$HERE/assets/libtalloc_real" "$WORK/assets/"
[ -d "$HERE/assets/frameworks" ] && cp -r "$HERE/assets/frameworks" "$WORK/assets/"

echo "== 4/7 aapt package =="
"$AAPT" package -f -M "$HERE/AndroidManifest.xml" -S "$HERE/res" -A "$WORK/assets" \
  -I "$PLATFORM_JAR" -F "$WORK/base.apk" --min-sdk-version 23 --target-sdk-version 23

echo "== 5/7 inject dex / libs / large assets =="
python3 - "$WORK" "$HERE" <<'PY'
import sys, os, zipfile
from pathlib import Path
work = Path(sys.argv[1]); here = Path(sys.argv[2])
apk = work / 'base.apk'

def add_entry(zf, name, path, compress=True):
    ct = zipfile.ZIP_DEFLATED if compress else zipfile.ZIP_STORED
    zf.write(path, name, compress_type=ct)

with zipfile.ZipFile(apk, 'a') as z:
    # dex
    z.write(work / 'dex' / 'classes.dex', 'classes.dex', compress_type=zipfile.ZIP_STORED)
    # native libs (stored)
    libroot = here / 'libpayload' / 'arm64-v8a'
    for f in sorted(libroot.glob('*')):
        if f.is_file():
            z.write(f, 'lib/arm64-v8a/' + f.name, compress_type=zipfile.ZIP_STORED)
    # large assets (already compressed formats -> stored)
    A = here / 'assets'
    for name in ['runtime.zip', 'rootfs.tar.gz', 'prebuilt_astrbot.tar.gz',
                 'prebuilt_koishi.tar.gz', 'prebuilt_nonebot2.tar.gz', 'prebuilt_yunzai.tar.gz']:
        z.write(A / name, 'assets/' + name, compress_type=zipfile.ZIP_STORED)
    for f in sorted((A / 'napcat').glob('*')):
        if f.is_file():
            z.write(f, 'assets/napcat/' + f.name, compress_type=zipfile.ZIP_STORED)
    # python host files (deflate)
    ai = here / 'aibot_assets'
    for f in sorted(ai.rglob('*')):
        if f.is_file():
            rel = f.relative_to(ai).as_posix()
            z.write(f, 'assets/aibot/' + rel, compress_type=zipfile.ZIP_DEFLATED)
print('injected assets')
PY

echo "== 6/7 zipalign =="
"$ZIPALIGN" -f 4 "$WORK/base.apk" "$WORK/aligned.apk"

echo "== 7/7 sign =="
if [ ! -f "$HERE/ciallo.keystore" ]; then
  "$KEYTOOL" -genkeypair -keystore "$HERE/ciallo.keystore" -alias arkstarlite \
    -storepass android -keypass android -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Ciallo,O=Local,C=CN" >/dev/null 2>&1
fi
"$APKSIGNER" sign --ks "$HERE/ciallo.keystore" --ks-pass pass:android \
  --key-pass pass:android --ks-key-alias arkstarlite --out "$OUT" "$WORK/aligned.apk"

ls -lh "$OUT"
echo "OK -> $OUT"
