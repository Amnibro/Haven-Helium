package com.havenapp.helium;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.os.Build;
import android.os.IBinder;
import android.os.PowerManager;
public class VoiceKeepAliveService extends Service {
    private static final String CH = "haven_voice";
    private static final int NID = 7201;
    private PowerManager.WakeLock wl;
    private boolean hasVoice;
    private boolean hasScreen;
    @Override public IBinder onBind(Intent i) { return null; }
    private void ensureChannel() {
        if (Build.VERSION.SDK_INT < 26) return;
        NotificationManager nm = getSystemService(NotificationManager.class);
        if (nm != null) nm.createNotificationChannel(new NotificationChannel(CH, "Haven Voice & Screen Share", NotificationManager.IMPORTANCE_LOW));
    }
    private Notification buildNotif() {
        Intent ti = new Intent(this, HavenActivity.class);
        ti.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent pi = PendingIntent.getActivity(this, 7202, ti, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        String txt = hasScreen ? (hasVoice ? "Voice call & screen share active" : "Screen share active") : "Voice call active · Tap to return";
        Notification.Builder nb = Build.VERSION.SDK_INT >= 26 ? new Notification.Builder(this, CH) : new Notification.Builder(this);
        return nb.setSmallIcon(android.R.drawable.stat_sys_headset).setContentTitle("Haven").setContentText(txt).setOngoing(true).setContentIntent(pi).build();
    }
    @Override public int onStartCommand(Intent i, int flags, int startId) {
        String mode = i != null ? i.getStringExtra("mode") : "voice";
        boolean stop = i != null && i.getBooleanExtra("stop", false);
        if ("screen".equals(mode)) hasScreen = !stop; else hasVoice = !stop;
        if (!hasVoice && !hasScreen) { stopSelf(); return START_NOT_STICKY; }
        ensureChannel();
        if (wl == null) {
            PowerManager pm = (PowerManager) getSystemService(POWER_SERVICE);
            if (pm != null) { wl = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "haven:voice"); wl.acquire(4L * 3600_000L); }
        }
        Notification n = buildNotif();
        try {
            if (Build.VERSION.SDK_INT >= 30) {
                int tp = (hasVoice ? ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE : 0) | (hasScreen ? ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION : 0);
                startForeground(NID, n, tp != 0 ? tp : ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE);
            } else { startForeground(NID, n); }
        } catch (Throwable e) { e.printStackTrace(); }
        return START_STICKY;
    }
    @Override public void onDestroy() {
        if (wl != null && wl.isHeld()) { try { wl.release(); } catch (Throwable ignored) {} }
        wl = null;
        stopForeground(true);
        super.onDestroy();
    }
}
