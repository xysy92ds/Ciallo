package com.arkstar.lite;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.os.SystemClock;

/** 10 分钟一次的轻量巡检：服务被杀时尝试拉起（电量白名单下更可靠）。 */
public class KeepAliveReceiver extends BroadcastReceiver {

    private static final int REQ = 9001;
    private static final long INTERVAL_MS = 10L * 60L * 1000L;

    @Override
    public void onReceive(Context context, Intent intent) {
        try {
            if (!BotService.running) {
                android.util.Log.i("botagent", "KEEPALIVE 发现服务不在，尝试拉起");
                Intent i = new Intent(context, BotService.class);
                if (Build.VERSION.SDK_INT >= 26) {
                    context.startForegroundService(i);
                } else {
                    context.startService(i);
                }
            }
        } catch (Throwable ignored) {
        }
        try {
            schedule(context);
        } catch (Throwable ignored) {
        }
    }

    static void schedule(Context ctx) {
        try {
            AlarmManager am = (AlarmManager) ctx.getSystemService(Context.ALARM_SERVICE);
            if (am == null) {
                return;
            }
            Intent i = new Intent(ctx, KeepAliveReceiver.class);
            i.setAction("com.arkstar.lite.KEEPALIVE");
            int flags = PendingIntent.FLAG_UPDATE_CURRENT;
            if (Build.VERSION.SDK_INT >= 23) {
                flags |= PendingIntent.FLAG_IMMUTABLE;
            }
            PendingIntent pi = PendingIntent.getBroadcast(ctx, REQ, i, flags);
            long first = SystemClock.elapsedRealtime() + INTERVAL_MS;
            am.setInexactRepeating(AlarmManager.ELAPSED_REALTIME_WAKEUP,
                    first, INTERVAL_MS, pi);
        } catch (Throwable ignored) {
        }
    }
}
