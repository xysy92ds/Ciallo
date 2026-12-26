# Ciallo

> 一个把好用的机器人框架，装进闲置安卓手机的轻量宿主。
> 不需要 root、不需要 Shizuku、不需要常开的电脑。

Ciallo（原 Arkstar Lite）保留 Arkstar Host 的框架宿主能力，但去掉了内置机器人，精简成只做三件事：**管理框架、托管 QQ 协议端、配置模型**。内置 AstrBot / Koishi / NoneBot2 / Trss-Yunzai 四个框架，开箱即用。

## 特点

- **无内置机器人**：只做宿主，不抢框架的活；一次只允许一个框架接入 QQ。
- **开箱即用**：PRoot Ubuntu、运行时、NapCat、四个框架都在 APK 里，只有 Linux QQ 安装包由用户自己导入。
- **插件市场**：AstrBot 市场、Koishi 市场、本地 `.fwpkg` 框架导入。
- **统一配置**：一个扫码入口；一份模型 Key（支持自动检测服务商可用模型）；AstrBot 卡片可检查/触发更新。
- **面板文件上传**：AstrBot 面板内可直接选择手机文件（插件 zip、备份上传/导入）；「插件 → 本地框架包」只用于 .fwpkg 框架包。
- **保活与自愈**：前台服务 + 唤醒锁 + 电池白名单 + 定时看门狗；控制台显示后台状态并直达系统设置。
- **外观**：四套角色主题（晴空 / 桃桃 / 雪白 / 暖阳），默认第三套「雪白」。设置里「主题与图标」可同时切换界面配色和桌面图标（四套图标随包内置）。
- **名字/图标**：应用显示名已改为 Ciallo；内部包名保持 `com.arkstar.lite`、签名保持不变，因此旧版 Arkstar Lite 可直接覆盖安装，无需卸载，QQ 登录、模型 Key、框架数据都保留。

## 主题

| 晴空 | 桃桃 | 雪白（默认） | 暖阳 |
|:---:|:---:|:---:|:---:|
| ![晴空](apk_src_v2/res/mipmap-xxxhdpi/ic_ciallo_blue.png) | ![桃桃](apk_src_v2/res/mipmap-xxxhdpi/ic_ciallo_pink.png) | ![雪白](apk_src_v2/res/mipmap-xxxhdpi/ic_ciallo_snow.png) | ![暖阳](apk_src_v2/res/mipmap-xxxhdpi/ic_ciallo_gold.png) |

在「设置 → 主题与图标」里选择，界面配色和桌面图标会一起切换；每套主题有不同的小粒子特效。

## 安装

APK 在 [Releases](https://github.com/xysy92ds/Ciallo/releases) 里；也可以直接安装本地已构建的 `Ciallo.apk`。

- 版本：Ciallo 1.0.2（versionCode 3002）
- 签名：debug 本地签名（与 Arkstar Lite 2.x 同一证书）
- 覆盖安装即可升级，不需要先删除旧版
- 如果手机之前装的是其它签名的 Arkstar Host，需要先卸载旧版再安装

## 致谢与借鉴

- 最初的框架宿主思路和部分实现参考了 [Yehua-1145/Arkstar-Host](https://github.com/Yehua-1145/Arkstar-Host)（old README 存于 [docs/README-arkstar-host.md](docs/README-arkstar-host.md)）。现在的 Ciallo 已做了较大重构：移除内置机器人、重写控制台和引导、重新设计主题/图标/保活引导等。
- 感谢 AstrBot、Koishi、NoneBot2、Trss-Yunzai、NapCat 等生态。
- 角色主题图由项目维护者提供。
- 许可证沿用原项目的 Noncommercial 1.0，版权声明见 [LICENSE](LICENSE)；请勿用于商业用途。

## 构建

```bash
cd apk_src_v2
bash build_linux.sh
```

需要 Android SDK（android-34 platform、build-tools d8）、aapt、zipalign、apksigner 和 JDK 17+。源码仓库不包含大体积运行时（`runtime.zip`、`rootfs.tar.gz`、`prebuilt_*.tar.gz`、`NapCat.Shell.zip`）；这些在 Release APK 内随包分发，构建前需要自行补齐到 `apk_src_v2/assets/`。
