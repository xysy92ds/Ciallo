package com.arkstar.lite;

/** 进程内协议端启动互斥：同一时间只允许一个 NapCat/QQ 实例被拉起。 */
final class ProtoBoot {

    private static final Object LOCK = new Object();
    private static boolean held = false;
    private static String owner = "";

    private ProtoBoot() {
    }

    static boolean tryAcquire(String who) {
        synchronized (LOCK) {
            if (held) {
                return false;
            }
            held = true;
            owner = who == null ? "" : who;
            android.util.Log.i("botagent", "PROTO BOOT acquire " + owner);
            return true;
        }
    }

    static void release() {
        synchronized (LOCK) {
            if (held) {
                android.util.Log.i("botagent", "PROTO BOOT release " + owner);
            }
            held = false;
            owner = "";
            LOCK.notifyAll();
        }
    }

    static boolean isHeld() {
        synchronized (LOCK) {
            return held;
        }
    }

    /** 等当前持有点释放（最长 timeoutMs），不负责占用。 */
    static boolean waitFree(long timeoutMs) {
        long end = System.currentTimeMillis() + timeoutMs;
        synchronized (LOCK) {
            while (held) {
                long left = end - System.currentTimeMillis();
                if (left <= 0) {
                    return false;
                }
                try {
                    LOCK.wait(Math.min(left, 500L));
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    return false;
                }
            }
            return true;
        }
    }
}
