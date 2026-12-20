package com.havenapp.helium;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileOutputStream;
import java.io.FileReader;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import org.json.JSONObject;
public class UnifiedPushReceiver extends BroadcastReceiver {
    private static void save(File f, String s) {
        try {
            File tmp = new File(f.getPath() + ".tmp");
            try (FileOutputStream os = new FileOutputStream(tmp)) { os.write(s.getBytes(StandardCharsets.UTF_8)); }
            tmp.renameTo(f);
        } catch (Throwable ignored) {}
    }
    private static void postEndpoint(File dir, String ep) {
        File sf = new File(dir, "up-server.txt");
        if (!sf.exists()) return;
        new Thread(() -> {
            try {
                String base = "", tok = "";
                try (BufferedReader br = new BufferedReader(new FileReader(sf))) {
                    String l1 = br.readLine(), l2 = br.readLine();
                    if (l1 != null) base = l1.trim();
                    if (l2 != null) tok = l2.trim();
                }
                if (base.isEmpty() || tok.isEmpty()) return;
                HttpURLConnection cn = (HttpURLConnection) new URL(base + "/api/push/unifiedpush").openConnection();
                cn.setRequestMethod("POST");
                cn.setConnectTimeout(8000);
                cn.setReadTimeout(8000);
                cn.setDoOutput(true);
                cn.setRequestProperty("Authorization", "Bearer " + tok);
                cn.setRequestProperty("Content-Type", "application/json");
                byte[] body = new JSONObject().put("endpoint", ep).toString().getBytes(StandardCharsets.UTF_8);
                try (OutputStream os = cn.getOutputStream()) { os.write(body); }
                int code = cn.getResponseCode();
                cn.disconnect();
                save(new File(dir, "up-status.txt"), code >= 200 && code < 300 ? "Registered" : ("Endpoint ready (" + code + ")"));
            } catch (Throwable e) { save(new File(dir, "up-status.txt"), "Endpoint ready"); }
        }).start();
    }
    @Override public void onReceive(Context ctx, Intent in) {
        if (ctx == null || in == null || in.getAction() == null) return;
        String act = in.getAction();
        File dir = ctx.getFilesDir();
        if ("org.unifiedpush.android.connector.NEW_ENDPOINT".equals(act)) {
            String ep = in.getStringExtra("endpoint");
            if (ep != null && !ep.isEmpty()) {
                save(new File(dir, "up-endpoint.txt"), ep);
                save(new File(dir, "up-status.txt"), "Registered");
                postEndpoint(dir, ep);
            }
        } else if ("org.unifiedpush.android.connector.UNREGISTERED".equals(act)) {
            new File(dir, "up-endpoint.txt").delete();
            save(new File(dir, "up-status.txt"), "Unregistered");
        } else if ("org.unifiedpush.android.connector.REGISTRATION_FAILED".equals(act)) {
            String r = in.getStringExtra("message");
            save(new File(dir, "up-status.txt"), r != null && !r.isEmpty() ? ("Failed: " + r) : "Registration failed");
        } else if ("org.unifiedpush.android.connector.MESSAGE".equals(act)) {
            byte[] raw = in.getByteArrayExtra("bytesMessage");
            String msg = raw != null ? new String(raw, StandardCharsets.UTF_8) : in.getStringExtra("message");
            if (msg == null) msg = "New Haven message";
            String title = "Haven", body = msg;
            try {
                JSONObject o = new JSONObject(msg);
                if (o.has("title")) title = o.optString("title", "Haven");
                if (o.has("body")) body = o.optString("body", msg);
            } catch (Throwable ignored) {}
            NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm == null) return;
            if (Build.VERSION.SDK_INT >= 26) nm.createNotificationChannel(new NotificationChannel("haven_msg", "Haven Messages", NotificationManager.IMPORTANCE_HIGH));
            Intent ti = new Intent(ctx, HavenActivity.class);
            ti.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP | Intent.FLAG_ACTIVITY_CLEAR_TOP);
            PendingIntent pi = PendingIntent.getActivity(ctx, 7301, ti, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
            Notification.Builder nb = Build.VERSION.SDK_INT >= 26 ? new Notification.Builder(ctx, "haven_msg") : new Notification.Builder(ctx);
            nb.setSmallIcon(android.R.drawable.sym_action_chat).setContentTitle(title).setContentText(body).setAutoCancel(true).setContentIntent(pi);
            nm.notify(7300 + (int) (System.currentTimeMillis() % 40), nb.build());
        }
    }
}
