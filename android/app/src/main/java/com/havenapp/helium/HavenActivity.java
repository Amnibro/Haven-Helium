package com.havenapp.helium;
import android.Manifest;
import android.app.KeyguardManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.PictureInPictureParams;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.ComponentName;
import android.content.ContentValues;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.pm.ResolveInfo;
import android.content.res.Configuration;
import android.database.Cursor;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Insets;
import android.graphics.Paint;
import android.graphics.PixelFormat;
import android.hardware.display.DisplayManager;
import android.hardware.display.VirtualDisplay;
import android.media.Image;
import android.media.ImageReader;
import android.media.projection.MediaProjection;
import android.media.projection.MediaProjectionManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.FileObserver;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.ParcelFileDescriptor;
import android.provider.MediaStore;
import android.provider.OpenableColumns;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.text.InputType;
import android.util.DisplayMetrics;
import android.util.Rational;
import android.util.SparseArray;
import android.view.HapticFeedbackConstants;
import android.view.KeyEvent;
import android.view.MotionEvent;
import android.view.View;
import android.view.WindowInsets;
import android.window.OnBackInvokedCallback;
import android.window.OnBackInvokedDispatcher;
import android.view.autofill.AutofillManager;
import android.view.autofill.AutofillValue;
import android.widget.EditText;
import android.widget.RelativeLayout;
import android.system.Os;
import android.system.OsConstants;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileDescriptor;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.FileReader;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URI;
import java.net.URL;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import java.security.SecureRandom;
import java.security.cert.Certificate;
import java.util.Arrays;
import java.util.Base64;
import java.util.Enumeration;
import java.util.List;
import java.util.Locale;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;
import org.libsdl.app.SDLActivity;
import org.libsdl.app.SDLSurface;
public class HavenActivity extends SDLActivity {
    private EditText afUser;
    private EditText afPass;
    private FileObserver afObs;
    private boolean afPending;
    private static final int REQ_PICK = 7071;
    private static final int REQ_PERM = 7072;
    private static final int REQ_AUTH = 7073;
    private static final int REQ_SCR = 7074;
    private static final String VAULT_ALIAS = "haven_helium_vault_v1";
    private static final String[] ICON_KEYS = new String[] { "haven", "matrix", "ffx", "tron", "nord", "braid", "gospel", "midnight" };
    private static final String[] ICON_CLS = new String[] { "com.havenapp.helium.HavenIconDefault", "com.havenapp.helium.HavenIconMatrix", "com.havenapp.helium.HavenIconFfx", "com.havenapp.helium.HavenIconTron", "com.havenapp.helium.HavenIconNord", "com.havenapp.helium.HavenIconBraid", "com.havenapp.helium.HavenIconGospel", "com.havenapp.helium.HavenIconMidnight" };
    private MediaProjection scrProj;
    private VirtualDisplay scrDisp;
    private ImageReader scrReader;
    private HandlerThread scrThread;
    private File scrDir;
    private long scrLastMs;
    private int notifSeq = 1;
    private int vaultFd = -1;
    private String afLastKind = "none";
    private String copyUri(Uri uri, String prefix) {
        String name = "file";
        try (Cursor c = getContentResolver().query(uri, null, null, null, null)) {
            if (c != null && c.moveToFirst()) {
                int idx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME);
                if (idx >= 0 && c.getString(idx) != null) name = c.getString(idx);
            }
        } catch (Throwable ignored) {}
        String safe = name.replaceAll("[^A-Za-z0-9._-]", "_");
        if (safe.isEmpty()) safe = "file";
        File dst = new File(getCacheDir(), prefix + safe);
        try (InputStream in = getContentResolver().openInputStream(uri); FileOutputStream out = new FileOutputStream(dst)) {
            if (in == null) return "";
            byte[] buf = new byte[16384];
            int n;
            while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
            return dst.getPath();
        } catch (Throwable e) { return ""; }
    }
    private static boolean isLocalHost(String host) {
        if (host == null || host.isEmpty()) return false;
        String h = host.toLowerCase(Locale.US);
        if (h.startsWith("[") && h.endsWith("]")) h = h.substring(1, h.length() - 1);
        if (h.equals("localhost") || h.equals("::1") || h.endsWith(".local")) return true;
        if ((h.startsWith("fe80:") || h.startsWith("fc") || h.startsWith("fd")) && h.indexOf(':') >= 0) return true;
        String[] p = h.split("\\.", -1);
        if (p.length != 4) return false;
        int[] v = new int[4];
        for (int i = 0; i < 4; i++) {
            try { v[i] = Integer.parseInt(p[i]); } catch (Throwable e) { return false; }
            if (v[i] < 0 || v[i] > 255) return false;
        }
        return v[0] == 127 || v[0] == 10 || (v[0] == 192 && v[1] == 168) || (v[0] == 172 && v[1] >= 16 && v[1] <= 31) || (v[0] == 100 && v[1] >= 64 && v[1] <= 127);
    }
    private static boolean isAllowedMediaUrl(String u) {
        if (u == null) return false;
        if (u.startsWith("https://")) return true;
        if (!u.startsWith("http://")) return false;
        try { return isLocalHost(URI.create(u).getHost()); } catch (Throwable e) { return false; }
    }
    private void writeBytes(File f, byte[] data) throws Exception {
        File tmp = new File(f.getPath() + ".tmp");
        FileDescriptor fd = Os.open(tmp.getPath(), OsConstants.O_WRONLY | OsConstants.O_CREAT | OsConstants.O_TRUNC, 0600);
        try (FileOutputStream os = new FileOutputStream(fd)) { os.write(data); }
        tmp.renameTo(f);
    }
    private void initVaultKey(File dir) {
        try { new File(dir, "up-server.txt").delete(); } catch (Throwable ignored) {}
        byte[] key = null;
        char[] hex = null;
        try {
            KeyStore ks = KeyStore.getInstance("AndroidKeyStore");
            ks.load(null);
            SecretKey mk = ks.containsAlias(VAULT_ALIAS) ? (SecretKey) ks.getKey(VAULT_ALIAS, null) : null;
            if (mk == null) {
                KeyGenerator kg = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
                kg.init(new KeyGenParameterSpec.Builder(VAULT_ALIAS, KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT).setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).setKeySize(256).build());
                mk = kg.generateKey();
            }
            File vf = new File(dir, "vault.key");
            if (vf.exists() && vf.length() >= 28 && vf.length() <= 128) {
                byte[] raw = new byte[(int) vf.length()];
                try (FileInputStream in = new FileInputStream(vf)) {
                    int off = 0, n;
                    while (off < raw.length && (n = in.read(raw, off, raw.length - off)) > 0) off += n;
                }
                try {
                    Cipher c = Cipher.getInstance("AES/GCM/NoPadding");
                    c.init(Cipher.DECRYPT_MODE, mk, new GCMParameterSpec(128, raw, 0, 12));
                    byte[] dec = c.doFinal(raw, 12, raw.length - 12);
                    if (dec.length == 32) key = dec;
                } catch (Throwable ignored) {}
            }
            if (key == null) {
                key = new byte[32];
                new SecureRandom().nextBytes(key);
                Cipher c = Cipher.getInstance("AES/GCM/NoPadding");
                c.init(Cipher.ENCRYPT_MODE, mk);
                byte[] iv = c.getIV();
                byte[] ct = c.doFinal(key);
                byte[] blob = new byte[iv.length + ct.length];
                System.arraycopy(iv, 0, blob, 0, iv.length);
                System.arraycopy(ct, 0, blob, iv.length, ct.length);
                writeBytes(vf, blob);
            }
            char[] dg = "0123456789abcdef".toCharArray();
            hex = new char[64];
            for (int i = 0; i < 32; i++) {
                int v = key[i] & 255;
                hex[i * 2] = dg[(v >> 4) & 15];
                hex[i * 2 + 1] = dg[v & 15];
            }
            if (vaultFd >= 0) {
                try { ParcelFileDescriptor.adoptFd(vaultFd).close(); } catch (Throwable ignored) {}
                vaultFd = -1;
            }
            byte[] hb = new byte[64];
            for (int i = 0; i < 64; i++) hb[i] = (byte) hex[i];
            ParcelFileDescriptor[] pp = ParcelFileDescriptor.createPipe();
            try (FileOutputStream pos = new FileOutputStream(pp[1].getFileDescriptor())) { pos.write(hb); } finally {
                Arrays.fill(hb, (byte) 0);
                try { pp[1].close(); } catch (Throwable ignored) {}
            }
            vaultFd = pp[0].detachFd();
        } catch (Throwable e) { e.printStackTrace(); }
        finally {
            if (key != null) Arrays.fill(key, (byte) 0);
            if (hex != null) Arrays.fill(hex, '\0');
        }
    }
    private void writeText(File f, String s) {
        try {
            FileDescriptor fd = Os.open(f.getPath(), OsConstants.O_WRONLY | OsConstants.O_CREAT | OsConstants.O_TRUNC, 0600);
            try (FileOutputStream os = new FileOutputStream(fd)) { os.write(s.getBytes(StandardCharsets.UTF_8)); }
        } catch (Throwable e) { e.printStackTrace(); }
    }
    private void handleIntent(Intent in) {
        if (in == null) return;
        String act = in.getAction();
        File dir = getFilesDir();
        if (Intent.ACTION_VIEW.equals(act) && in.getData() != null) {
            writeText(new File(dir, "incoming-link.txt"), in.getData().toString());
        } else if (Intent.ACTION_SEND.equals(act)) {
            String tp = in.getType();
            if (tp != null && tp.startsWith("text/")) {
                CharSequence cs = in.getCharSequenceExtra(Intent.EXTRA_TEXT);
                if (cs != null) writeText(new File(dir, "incoming-share.txt"), "text\n" + cs.toString());
            } else {
                Uri u = Build.VERSION.SDK_INT >= 33 ? in.getParcelableExtra(Intent.EXTRA_STREAM, Uri.class) : in.getParcelableExtra(Intent.EXTRA_STREAM);
                if (u != null) {
                    String p = copyUri(u, "shared-");
                    if (!p.isEmpty()) writeText(new File(dir, "incoming-share.txt"), "file\n" + p);
                }
            }
        }
    }
    private File findEmojiFont(File dir) {
        File emj = new File(dir, "fonts/NotoColorEmoji.ttf");
        if (!emj.exists()) {
            for (String p : new String[] { "/system/fonts/SamsungColorEmoji.ttf", "/system/fonts/NotoColorEmojiLegacy.ttf", "/system/fonts/NotoColorEmoji.ttf" }) {
                File sf = new File(p);
                if (sf.exists() && sf.canRead()) return sf;
            }
        }
        return emj;
    }
    @Override protected String[] getArguments() {
        File dir = getFilesDir();
        float d = getResources().getDisplayMetrics().density;
        float fs = getResources().getConfiguration().fontScale;
        if (fs < 0.6f) fs = 0.6f; else if (fs > 2.0f) fs = 2.0f;
        File emj = findEmojiFont(dir);
        int vfd = vaultFd;
        vaultFd = -1;
        return new String[] { "--haven-dir", dir.getPath(), "--haven-fonts", new File(dir, "fonts").getPath(), "--haven-scale", String.format(Locale.US, "%.3f", d < 1f ? 1f : d), "--haven-fscale", String.format(Locale.US, "%.3f", fs), "--haven-emoji", emj.exists() ? emj.getPath() : "", "--haven-vfd", Integer.toString(vfd), "--haven-mobile" };
    }
    @Override public void onConfigurationChanged(Configuration nc) {
        super.onConfigurationChanged(nc);
        try {
            float d = getResources().getDisplayMetrics().density;
            float fs = nc != null && nc.fontScale > 0f ? nc.fontScale : getResources().getConfiguration().fontScale;
            if (fs < 0.6f) fs = 0.6f; else if (fs > 2.0f) fs = 2.0f;
            String sc = String.format(Locale.US, "%.3f", d < 1f ? 1f : d);
            String fsc = String.format(Locale.US, "%.3f", fs);
            Os.setenv("HN_SCALE", sc, true);
            Os.setenv("HN_FSCALE", fsc, true);
            writeText(new File(getFilesDir(), "scale.txt"), sc + "\n" + fsc + "\n");
        } catch (Throwable ignored) {}
    }
    @Override protected void onNewIntent(Intent in) { super.onNewIntent(in); setIntent(in); handleIntent(in); }
    @Override protected void onActivityResult(int req, int res, Intent data) {
        if (req == REQ_PICK) {
            File dir = getFilesDir();
            StringBuilder sb = new StringBuilder();
            if (res == RESULT_OK && data != null) {
                ClipData cd = data.getClipData();
                if (cd != null && cd.getItemCount() > 0) {
                    for (int i = 0; i < cd.getItemCount(); i++) {
                        Uri u = cd.getItemAt(i).getUri();
                        if (u != null) { String p = copyUri(u, "picked-"); if (!p.isEmpty()) sb.append(p).append('\n'); }
                    }
                } else if (data.getData() != null) {
                    String p = copyUri(data.getData(), "picked-");
                    if (!p.isEmpty()) sb.append(p).append('\n');
                }
            }
            writeText(new File(dir, "pick"), sb.toString());
            writeText(new File(dir, "pick.ok"), "1");
            return;
        }
        if (req == REQ_AUTH) {
            writeText(new File(getFilesDir(), "auth-res"), res == RESULT_OK ? "ok" : "cancel");
            return;
        }
        if (req == REQ_SCR) {
            if (res == RESULT_OK && data != null) startScreenCapture(res, data);
            else stopScreenShare();
            return;
        }
        super.onActivityResult(req, res, data);
    }
    private void startScreenCapture(int res, Intent data) {
        stopScreenShare();
        try {
            MediaProjectionManager mpm = (MediaProjectionManager) getSystemService(Context.MEDIA_PROJECTION_SERVICE);
            if (mpm == null) return;
            scrProj = mpm.getMediaProjection(res, data);
            if (scrProj == null) return;
            DisplayMetrics dm = getResources().getDisplayMetrics();
            int sw = Math.max(320, dm.widthPixels);
            int sh = Math.max(320, dm.heightPixels);
            if (sw > 720) { sh = (sh * 720) / sw; sw = 720; }
            sw &= ~1; sh &= ~1;
            scrThread = new HandlerThread("hv-scr");
            scrThread.start();
            Handler h = new Handler(scrThread.getLooper());
            scrReader = ImageReader.newInstance(sw, sh, PixelFormat.RGBA_8888, 2);
            final int fw = sw, fh = sh;
            scrReader.setOnImageAvailableListener(reader -> {
                Image img = null;
                try {
                    img = reader.acquireLatestImage();
                    if (img == null) return;
                    long now = System.currentTimeMillis();
                    if (now - scrLastMs < 180L) return;
                    scrLastMs = now;
                    Image.Plane pl = img.getPlanes()[0];
                    ByteBuffer buf = pl.getBuffer();
                    int ps = pl.getPixelStride();
                    int rs = pl.getRowStride();
                    int bw = fw + (rs - ps * fw) / Math.max(1, ps);
                    Bitmap raw = Bitmap.createBitmap(bw, fh, Bitmap.Config.ARGB_8888);
                    raw.copyPixelsFromBuffer(buf);
                    Bitmap bm = bw == fw ? raw : Bitmap.createBitmap(raw, 0, 0, fw, fh);
                    if (bm != raw) raw.recycle();
                    File outDir = scrDir != null ? scrDir : getFilesDir();
                    outDir.mkdirs();
                    File tmp = new File(outDir, "shot.tmp.jpg");
                    File dst = new File(outDir, "shot.jpg");
                    try (FileOutputStream fos = new FileOutputStream(tmp)) { bm.compress(Bitmap.CompressFormat.JPEG, 75, fos); }
                    bm.recycle();
                    tmp.renameTo(dst);
                } catch (Throwable ignored) {} finally { if (img != null) img.close(); }
            }, h);
            scrProj.registerCallback(new MediaProjection.Callback() {
                @Override public void onStop() { runOnUiThread(() -> stopScreenShare()); }
            }, h);
            scrDisp = scrProj.createVirtualDisplay("HavenScreen", sw, sh, dm.densityDpi, DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR, scrReader.getSurface(), null, h);
        } catch (Throwable e) { e.printStackTrace(); stopScreenShare(); }
    }
    private void stopScreenShare() {
        try { if (scrDisp != null) scrDisp.release(); } catch (Throwable ignored) {}
        try { if (scrReader != null) scrReader.close(); } catch (Throwable ignored) {}
        try { if (scrProj != null) scrProj.stop(); } catch (Throwable ignored) {}
        try { if (scrThread != null) scrThread.quitSafely(); } catch (Throwable ignored) {}
        scrDisp = null; scrReader = null; scrProj = null; scrThread = null;
        try {
            Intent si = new Intent(this, VoiceKeepAliveService.class);
            si.putExtra("mode", "screen");
            si.putExtra("stop", true);
            startService(si);
        } catch (Throwable ignored) {}
    }
    private void switchLauncherIcon(String key) {
        int idx = 0;
        for (int i = 0; i < ICON_KEYS.length; i++) if (ICON_KEYS[i].equals(key)) { idx = i; break; }
        PackageManager pm = getPackageManager();
        pm.setComponentEnabledSetting(new ComponentName(this, ICON_CLS[idx]), PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP);
        for (int i = 0; i < ICON_CLS.length; i++) {
            if (i == idx) continue;
            pm.setComponentEnabledSetting(new ComponentName(this, ICON_CLS[i]), PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP);
        }
    }
    private boolean handleBackPress() {
        boolean grab = false;
        try (BufferedReader br = new BufferedReader(new FileReader(new File(getFilesDir(), "back-grab")))) {
            grab = "1".equals(br.readLine());
        } catch (Throwable ignored) {}
        if (grab) {
            writeText(new File(getFilesDir(), "back-press"), "1");
            return true;
        }
        moveTaskToBack(true);
        return true;
    }
    @Override public boolean dispatchKeyEvent(KeyEvent ev) {
        if (ev != null && ev.getKeyCode() == KeyEvent.KEYCODE_BACK) {
            if (ev.getAction() == KeyEvent.ACTION_DOWN) return handleBackPress();
            return true;
        }
        return super.dispatchKeyEvent(ev);
    }
    @Override public boolean onKeyDown(int keyCode, KeyEvent ev) {
        if (keyCode == KeyEvent.KEYCODE_BACK) return handleBackPress();
        return super.onKeyDown(keyCode, ev);
    }
    @Override protected String[] getLibraries() { return new String[] { "main" }; }
    private void writeAutofillFill() {
        String u = afUser != null && afUser.getText() != null ? afUser.getText().toString() : "";
        String p = afPass != null && afPass.getText() != null ? afPass.getText().toString() : "";
        if (u.isEmpty() && p.isEmpty()) return;
        try {
            Base64.Encoder enc = Base64.getEncoder();
            byte[] out = (enc.encodeToString(u.getBytes(StandardCharsets.UTF_8)) + "\n" + enc.encodeToString(p.getBytes(StandardCharsets.UTF_8))).getBytes(StandardCharsets.US_ASCII);
            File f = new File(getFilesDir(), "af-fill.txt");
            FileDescriptor fd = Os.open(f.getPath(), OsConstants.O_WRONLY | OsConstants.O_CREAT | OsConstants.O_TRUNC, 0600);
            try (FileOutputStream os = new FileOutputStream(fd)) { os.write(out); }
        } catch (Throwable e) { e.printStackTrace(); }
        if (afUser != null) afUser.setText("");
        if (afPass != null) afPass.setText("");
    }
    private EditText makeAfEdit(String hint, int inputType) {
        EditText e = new EditText(this) {
            @Override public boolean onTouchEvent(MotionEvent ev) { return false; }
            @Override public void autofill(AutofillValue v) {
                super.autofill(v);
                if (v != null && v.isText() && !afPending) {
                    afPending = true;
                    runOnUiThread(() -> { afPending = false; writeAutofillFill(); });
                }
            }
        };
        e.setAlpha(0.01f);
        e.setBackground(null);
        e.setCursorVisible(false);
        e.setClickable(false);
        e.setLongClickable(false);
        e.setFocusable(false);
        e.setFocusableInTouchMode(false);
        e.setTextColor(0);
        e.setInputType(inputType);
        if (Build.VERSION.SDK_INT >= 26) {
            e.setImportantForAutofill(View.IMPORTANT_FOR_AUTOFILL_YES);
            e.setAutofillHints(hint);
        }
        return e;
    }
    private void initAutofill(File dir) {
        if (Build.VERSION.SDK_INT < 26 || mLayout == null) return;
        afUser = makeAfEdit(View.AUTOFILL_HINT_USERNAME, InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
        afPass = makeAfEdit(View.AUTOFILL_HINT_PASSWORD, InputType.TYPE_CLASS_TEXT | InputType.TYPE_TEXT_VARIATION_PASSWORD | InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
        RelativeLayout.LayoutParams pu = new RelativeLayout.LayoutParams(1, 1);
        RelativeLayout.LayoutParams pp = new RelativeLayout.LayoutParams(1, 1);
        mLayout.addView(afUser, pu);
        mLayout.addView(afPass, pp);
        int mask = FileObserver.MOVED_TO | FileObserver.CLOSE_WRITE;
        afObs = Build.VERSION.SDK_INT >= 29 ? new FileObserver(dir, mask) {
            @Override public void onEvent(int ev, String name) { handleAfEvent(dir, name); }
        } : new FileObserver(dir.getPath(), mask) {
            @Override public void onEvent(int ev, String name) { handleAfEvent(dir, name); }
        };
        afObs.startWatching();
    }
    private void handleAfEvent(File dir, String name) {
        if (name == null) return;
        if (name.equals("haptic-req")) {
            new File(dir, "haptic-req").delete();
            runOnUiThread(() -> { if (mSurface != null) mSurface.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS); });
            return;
        }
        if (name.equals("bg-task")) {
            new File(dir, "bg-task").delete();
            runOnUiThread(() -> moveTaskToBack(true));
            return;
        }
        if (name.equals("notify-req")) {
            File nf = new File(dir, "notify-req");
            String title = "Haven", body = "", code = "";
            try (BufferedReader br = new BufferedReader(new FileReader(nf))) {
                String l1 = br.readLine(), l2 = br.readLine(), l3 = br.readLine();
                if (l1 != null && !l1.isEmpty()) title = l1;
                if (l2 != null) body = l2;
                if (l3 != null) code = l3.trim();
            } catch (Throwable ignored) {}
            nf.delete();
            final String ft = title, fb = body, fc = code;
            runOnUiThread(() -> {
                if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                    requestPermissions(new String[] { Manifest.permission.POST_NOTIFICATIONS }, REQ_PERM);
                    return;
                }
                NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
                if (nm == null) return;
                if (Build.VERSION.SDK_INT >= 26) {
                    nm.createNotificationChannel(new NotificationChannel("haven_msg", "Haven Messages", NotificationManager.IMPORTANCE_HIGH));
                }
                Intent ti = new Intent(this, HavenActivity.class);
                ti.setAction(Intent.ACTION_VIEW);
                if (!fc.isEmpty()) ti.setData(Uri.parse("haven://channel/" + fc));
                ti.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP | Intent.FLAG_ACTIVITY_CLEAR_TOP);
                PendingIntent pi = PendingIntent.getActivity(this, notifSeq, ti, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
                Notification.Builder nb = Build.VERSION.SDK_INT >= 26 ? new Notification.Builder(this, "haven_msg") : new Notification.Builder(this);
                nb.setSmallIcon(android.R.drawable.sym_action_chat).setContentTitle(ft).setContentText(fb).setAutoCancel(true).setContentIntent(pi);
                nm.notify(7100 + (notifSeq++ % 50), nb.build());
            });
            return;
        }
        if (name.equals("play-video")) {
            File vf = new File(dir, "play-video");
            String url = "";
            try (BufferedReader br = new BufferedReader(new FileReader(vf))) { String l = br.readLine(); if (l != null) url = l.trim(); } catch (Throwable ignored) {}
            vf.delete();
            if (isAllowedMediaUrl(url)) {
                final String fu = url;
                runOnUiThread(() -> {
                    try {
                        Intent vi = new Intent(this, VideoViewerActivity.class);
                        vi.putExtra("url", fu);
                        startActivity(vi);
                    } catch (Throwable ignored) {}
                });
            }
            return;
        }
        if (name.equals("pip-req")) {
            new File(dir, "pip-req").delete();
            runOnUiThread(() -> {
                if (Build.VERSION.SDK_INT >= 26) {
                    try { enterPictureInPictureMode(new PictureInPictureParams.Builder().setAspectRatio(new Rational(16, 9)).build()); } catch (Throwable ignored) {}
                }
            });
            return;
        }
        if (name.equals("voice-svc")) {
            File vf = new File(dir, "voice-svc");
            String val = "0";
            try (BufferedReader br = new BufferedReader(new FileReader(vf))) { String l = br.readLine(); if (l != null) val = l.trim(); } catch (Throwable ignored) {}
            vf.delete();
            final boolean on = "1".equals(val);
            runOnUiThread(() -> {
                try {
                    Intent si = new Intent(this, VoiceKeepAliveService.class);
                    si.putExtra("mode", "voice");
                    si.putExtra("stop", !on);
                    if (on && Build.VERSION.SDK_INT >= 26) startForegroundService(si);
                    else startService(si);
                } catch (Throwable ignored) {}
            });
            return;
        }
        if (name.equals("auth-req")) {
            new File(dir, "auth-req").delete();
            runOnUiThread(() -> {
                KeyguardManager km = (KeyguardManager) getSystemService(Context.KEYGUARD_SERVICE);
                if (km == null || !km.isDeviceSecure()) { writeText(new File(dir, "auth-res"), "ok"); return; }
                Intent ai = km.createConfirmDeviceCredentialIntent("Unlock Haven", "Confirm device PIN, pattern, or biometrics");
                if (ai != null) { try { startActivityForResult(ai, REQ_AUTH); return; } catch (Throwable ignored) {} }
                writeText(new File(dir, "auth-res"), "cancel");
            });
            return;
        }
        if (name.equals("clip-img-req")) {
            new File(dir, "clip-img-req").delete();
            runOnUiThread(() -> {
                String path = "";
                try {
                    ClipboardManager cm = (ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE);
                    ClipData cd = cm != null ? cm.getPrimaryClip() : null;
                    if (cd != null && cd.getItemCount() > 0) {
                        Uri u = cd.getItemAt(0).getUri();
                        if (u != null) path = copyUri(u, "clip-");
                    }
                } catch (Throwable ignored) {}
                writeText(new File(dir, "pick"), path.isEmpty() ? "" : (path + "\n"));
                writeText(new File(dir, "pick.ok"), "1");
            });
            return;
        }
        if (name.equals("save-img-req")) {
            File sf = new File(dir, "save-img-req");
            String url = "";
            try (BufferedReader br = new BufferedReader(new FileReader(sf))) { String l = br.readLine(); if (l != null) url = l.trim(); } catch (Throwable ignored) {}
            sf.delete();
            if (isAllowedMediaUrl(url)) {
                final String fu = url;
                new Thread(() -> {
                    try {
                        HttpURLConnection cn = (HttpURLConnection) new URL(fu).openConnection();
                        cn.setConnectTimeout(8000);
                        cn.setReadTimeout(12000);
                        String mime = cn.getContentType();
                        if (mime == null || !mime.startsWith("image/")) mime = "image/jpeg";
                        String ext = mime.contains("png") ? ".png" : (mime.contains("webp") ? ".webp" : ".jpg");
                        ContentValues cv = new ContentValues();
                        cv.put(MediaStore.Images.Media.DISPLAY_NAME, "haven_" + System.currentTimeMillis() + ext);
                        cv.put(MediaStore.Images.Media.MIME_TYPE, mime);
                        if (Build.VERSION.SDK_INT >= 29) cv.put(MediaStore.Images.Media.RELATIVE_PATH, "Pictures/Haven");
                        Uri uri = getContentResolver().insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, cv);
                        if (uri != null) {
                            try (InputStream in = cn.getInputStream(); OutputStream out = getContentResolver().openOutputStream(uri)) {
                                if (out != null) {
                                    byte[] buf = new byte[16384];
                                    int n;
                                    while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
                                }
                            }
                        }
                        cn.disconnect();
                    } catch (Throwable ignored) {}
                }).start();
            }
            return;
        }
        if (name.equals("icon-req")) {
            File icf = new File(dir, "icon-req");
            String key = "haven";
            try (BufferedReader br = new BufferedReader(new FileReader(icf))) { String l = br.readLine(); if (l != null && !l.trim().isEmpty()) key = l.trim(); } catch (Throwable ignored) {}
            icf.delete();
            final String fk = key;
            runOnUiThread(() -> { try { switchLauncherIcon(fk); } catch (Throwable ignored) {} });
            return;
        }
        if (name.equals("scr-req")) {
            File scf = new File(dir, "scr-req");
            String l1 = "0", l2 = "";
            try (BufferedReader br = new BufferedReader(new FileReader(scf))) {
                String a = br.readLine(), b = br.readLine();
                if (a != null) l1 = a.trim();
                if (b != null) l2 = b.trim();
            } catch (Throwable ignored) {}
            scf.delete();
            final boolean on = "1".equals(l1);
            final String sd = l2;
            runOnUiThread(() -> {
                if (!on) { stopScreenShare(); return; }
                scrDir = sd.isEmpty() ? getFilesDir() : new File(sd);
                try {
                    Intent si = new Intent(this, VoiceKeepAliveService.class);
                    si.putExtra("mode", "screen");
                    si.putExtra("stop", false);
                    if (Build.VERSION.SDK_INT >= 26) startForegroundService(si);
                    else startService(si);
                    MediaProjectionManager mpm = (MediaProjectionManager) getSystemService(Context.MEDIA_PROJECTION_SERVICE);
                    if (mpm != null) startActivityForResult(mpm.createScreenCaptureIntent(), REQ_SCR);
                } catch (Throwable ignored) {}
            });
            return;
        }
        if (name.equals("up-req")) {
            new File(dir, "up-req").delete();
            new File(dir, "up-server.txt").delete();
            runOnUiThread(() -> {
                try {
                    Intent probe = new Intent("org.unifiedpush.android.distributor.REGISTER");
                    List<ResolveInfo> list = getPackageManager().queryBroadcastReceivers(probe, 0);
                    if (list == null || list.isEmpty()) {
                        writeText(new File(dir, "up-status.txt"), "No UP distributor (install ntfy)");
                        return;
                    }
                    String pkg = list.get(0).activityInfo.packageName;
                    Intent reg = new Intent("org.unifiedpush.android.distributor.REGISTER");
                    reg.setPackage(pkg);
                    reg.putExtra("application", getPackageName());
                    reg.putExtra("token", "haven-default");
                    sendBroadcast(reg);
                    writeText(new File(dir, "up-status.txt"), "Registering via " + pkg);
                } catch (Throwable e) { writeText(new File(dir, "up-status.txt"), "UnifiedPush error"); }
            });
            return;
        }
        if (name.equals("open-url")) {
            File uf = new File(dir, "open-url");
            String url = "";
            try (BufferedReader br = new BufferedReader(new FileReader(uf))) { String l = br.readLine(); if (l != null) url = l.trim(); } catch (Throwable ignored) {}
            uf.delete();
            if (url.startsWith("http://") || url.startsWith("https://")) {
                final String fu = url;
                runOnUiThread(() -> { try { startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse(fu))); } catch (Throwable ignored) {} });
            }
            return;
        }
        if (name.equals("perm-req")) {
            File pf = new File(dir, "perm-req");
            String kind = "";
            try (BufferedReader br = new BufferedReader(new FileReader(pf))) { String l = br.readLine(); if (l != null) kind = l.trim(); } catch (Throwable ignored) {}
            pf.delete();
            final String perm = "cam".equals(kind) ? Manifest.permission.CAMERA : Manifest.permission.RECORD_AUDIO;
            runOnUiThread(() -> {
                if (Build.VERSION.SDK_INT >= 23 && checkSelfPermission(perm) != PackageManager.PERMISSION_GRANTED) {
                    requestPermissions(new String[] { perm }, REQ_PERM);
                }
            });
            return;
        }
        if (name.equals("emoji-req")) {
            File er = new File(dir, "emoji-req");
            File cdir = new File(dir, "emoji-cache");
            cdir.mkdirs();
            try (BufferedReader br = new BufferedReader(new FileReader(er))) {
                Paint pt = new Paint(Paint.ANTI_ALIAS_FLAG);
                pt.setTextSize(25f);
                pt.setTextAlign(Paint.Align.CENTER);
                String ln;
                while ((ln = br.readLine()) != null) {
                    int cp;
                    try { cp = Integer.parseInt(ln.trim()); } catch (Throwable ignored) { continue; }
                    if (cp < 128 || cp > 0x10FFFF) continue;
                    File outf = new File(cdir, cp + ".rgba");
                    if (outf.exists() && outf.length() == 32 * 32 * 4) continue;
                    Bitmap bm = Bitmap.createBitmap(32, 32, Bitmap.Config.ARGB_8888);
                    Canvas cv = new Canvas(bm);
                    String txt = new String(Character.toChars(cp)) + (cp <= 0xFFFF ? "\uFE0F" : "");
                    Paint.FontMetrics fm = pt.getFontMetrics();
                    cv.drawText(txt, 16f, 16f - (fm.ascent + fm.descent) * 0.5f, pt);
                    int[] px = new int[32 * 32];
                    bm.getPixels(px, 0, 32, 0, 0, 32, 32);
                    bm.recycle();
                    byte[] rgba = new byte[32 * 32 * 4];
                    for (int i = 0; i < px.length; i++) {
                        int v = px[i];
                        rgba[i * 4] = (byte) ((v >> 16) & 255);
                        rgba[i * 4 + 1] = (byte) ((v >> 8) & 255);
                        rgba[i * 4 + 2] = (byte) (v & 255);
                        rgba[i * 4 + 3] = (byte) ((v >>> 24) & 255);
                    }
                    File tmp = new File(cdir, cp + ".rgba.tmp");
                    try (FileOutputStream fos = new FileOutputStream(tmp)) { fos.write(rgba); }
                    tmp.renameTo(outf);
                }
            } catch (Throwable ignored) {}
            er.delete();
            return;
        }
        if (name.equals("pick-req")) {
            boolean many = false;
            File pr = new File(dir, "pick-req");
            try (BufferedReader br = new BufferedReader(new FileReader(pr))) { many = "many".equals(br.readLine()); } catch (Throwable ignored) {}
            pr.delete();
            final boolean fmany = many;
            runOnUiThread(() -> {
                Intent i = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                i.addCategory(Intent.CATEGORY_OPENABLE);
                i.setType("*/*");
                if (fmany) i.putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true);
                try { startActivityForResult(i, REQ_PICK); } catch (Throwable e) { writeText(new File(dir, "pick"), ""); writeText(new File(dir, "pick.ok"), "1"); }
            });
            return;
        }
        if (name.equals("af-commit")) {
            new File(dir, "af-commit").delete();
            runOnUiThread(() -> {
                if (Build.VERSION.SDK_INT >= 26) {
                    AutofillManager am = getSystemService(AutofillManager.class);
                    if (am != null) am.commit();
                }
            });
            return;
        }
        if (!name.equals("af-state.txt")) return;
        String kind = "none"; int x = 0, y = 0, w = 1, h = 1;
        try (BufferedReader br = new BufferedReader(new FileReader(new File(dir, "af-state.txt")))) {
            String k = br.readLine(); if (k != null) kind = k.trim();
            String sx = br.readLine(), sy = br.readLine(), sw = br.readLine(), sh = br.readLine();
            if (sx != null) x = Integer.parseInt(sx.trim());
            if (sy != null) y = Integer.parseInt(sy.trim());
            if (sw != null) w = Math.max(1, Integer.parseInt(sw.trim()));
            if (sh != null) h = Math.max(1, Integer.parseInt(sh.trim()));
        } catch (Throwable ignored) { return; }
        final String fk = kind; final int fx = x, fy = y, fw = w, fh = h;
        runOnUiThread(() -> {
            if (Build.VERSION.SDK_INT < 26 || afUser == null || afPass == null) return;
            EditText target = (fk.equals("user") || fk.equals("email")) ? afUser : ((fk.equals("pass") || fk.equals("vpass")) ? afPass : null);
            if (target == null) { afLastKind = fk; return; }
            RelativeLayout.LayoutParams lp = new RelativeLayout.LayoutParams(fw, fh);
            lp.leftMargin = fx; lp.topMargin = fy;
            target.setLayoutParams(lp);
            if (!fk.equals(afLastKind)) {
                afLastKind = fk;
                AutofillManager am = getSystemService(AutofillManager.class);
                if (am != null) am.requestAutofill(target);
            }
        });
    }
    private void exportRoots(File dir) {
        try {
            File cd = new File(dir, "certs"); cd.mkdirs();
            File pem = new File(cd, "android-roots.pem");
            if (pem.exists() && pem.length() > 1000 && System.currentTimeMillis() - pem.lastModified() < 7L * 86400_000L) return;
            KeyStore ks = KeyStore.getInstance("AndroidCAStore"); ks.load(null, null);
            Base64.Encoder enc = Base64.getMimeEncoder(64, new byte[] { '\n' });
            StringBuilder sb = new StringBuilder(262144);
            for (Enumeration<String> e = ks.aliases(); e.hasMoreElements(); ) {
                String a = e.nextElement();
                Certificate c = ks.getCertificate(a);
                if (c == null) continue;
                sb.append("-----BEGIN CERTIFICATE-----\n").append(enc.encodeToString(c.getEncoded())).append("\n-----END CERTIFICATE-----\n");
            }
            try (FileOutputStream out = new FileOutputStream(pem)) { out.write(sb.toString().getBytes(StandardCharsets.US_ASCII)); }
        } catch (Throwable e) { e.printStackTrace(); }
    }
    private void copyTree(String src, File dst) throws Exception {
        String[] kids = getAssets().list(src);
        if (kids != null && kids.length > 0) {
            dst.mkdirs();
            for (String k : kids) copyTree(src + "/" + k, new File(dst, k));
            return;
        }
        File p = dst.getParentFile();
        if (p != null) p.mkdirs();
        try (InputStream in = getAssets().open(src); FileOutputStream out = new FileOutputStream(dst)) {
            byte[] buf = new byte[16384];
            int n;
            while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
        }
    }
    @Override protected SDLSurface createSDLSurface(Context c) {
        SDLSurface s = new SDLSurface(c) {
            @Override public WindowInsets onApplyWindowInsets(View v, WindowInsets w) {
                WindowInsets r = super.onApplyWindowInsets(v, w);
                if (Build.VERSION.SDK_INT >= 30) { Insets i = w.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout()); Insets k = w.getInsets(WindowInsets.Type.ime()); SDLActivity.onNativeInsetsChanged(i.left, i.right, i.top, Math.max(i.bottom, k.bottom)); }
                return r;
            }
        };
        if (Build.VERSION.SDK_INT >= 26) s.setDefaultFocusHighlightEnabled(false);
        return s;
    }
    @Override protected void onCreate(Bundle b) {
        try {
            File dir = getFilesDir();
            File f = new File(dir, "haven-out.txt");
            FileDescriptor fd = Os.open(f.getPath(), OsConstants.O_WRONLY | OsConstants.O_CREAT | OsConstants.O_TRUNC, 0600);
            Os.dup2(fd, 1); Os.dup2(fd, 2); Os.close(fd);
            File i18n = new File(dir, "res/i18n/own-EN.json");
            File fnt = new File(dir, "fonts/Archivo-Regular.otf");
            File djv = new File(dir, "fonts/DejaVuSans.ttf");
            File icn = new File(dir, "fonts/haven_icons_native.ttf");
            if (!i18n.exists()) copyTree("res", new File(dir, "res"));
            if (!fnt.exists() || !djv.exists() || !icn.exists()) copyTree("fonts", new File(dir, "fonts"));
            File emj = findEmojiFont(dir);
            exportRoots(dir);
            initVaultKey(dir);
            float d = getResources().getDisplayMetrics().density;
            float fs = getResources().getConfiguration().fontScale;
            if (fs < 0.6f) fs = 0.6f; else if (fs > 2.0f) fs = 2.0f;
            Os.setenv("HAVEN_DATA", dir.getPath(), true);
            Os.setenv("HN_DIR", dir.getPath(), true);
            Os.setenv("HOME", dir.getPath(), true);
            Os.setenv("XDG_CACHE_HOME", getCacheDir().getPath(), true);
            Os.setenv("HN_FONTS", new File(dir, "fonts").getPath(), true);
            if (emj.exists()) Os.setenv("HN_EMOJI", emj.getPath(), true);
            Os.setenv("HN_NO_CHMOD", "1", true);
            Os.setenv("HN_NO_FC", "1", true);
            Os.setenv("HN_MOBILE", "1", true);
            Os.setenv("HN_SCALE", String.format(Locale.US, "%.3f", d < 1f ? 1f : d), true);
            Os.setenv("HN_FSCALE", String.format(Locale.US, "%.3f", fs), true);
            if (new File(dir, "gpu-debug").exists()) { Os.setenv("SDL_LOGGING", "gpu=verbose,*=info", true); Os.setenv("HELIUM_GFX_DEBUG", "1", true); }
        } catch (Throwable e) { e.printStackTrace(); }
        super.onCreate(b);
        if (Build.VERSION.SDK_INT >= 33) {
            getOnBackInvokedDispatcher().registerOnBackInvokedCallback(OnBackInvokedDispatcher.PRIORITY_DEFAULT, () -> handleBackPress());
        }
        initAutofill(getFilesDir());
        handleIntent(getIntent());
    }
    @Override protected void onDestroy() {
        stopScreenShare();
        if (vaultFd >= 0) { try { ParcelFileDescriptor.adoptFd(vaultFd).close(); } catch (Throwable ignored) {} vaultFd = -1; }
        if (afObs != null) { afObs.stopWatching(); afObs = null; }
        super.onDestroy();
    }
}
