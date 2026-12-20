package com.havenapp.helium;
import android.Manifest;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.ClipData;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.database.Cursor;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Insets;
import android.graphics.Paint;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.FileObserver;
import android.provider.OpenableColumns;
import android.text.InputType;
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
import java.io.FileOutputStream;
import java.io.FileReader;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.security.KeyStore;
import java.security.cert.Certificate;
import java.util.Base64;
import java.util.Enumeration;
import java.util.Locale;
import org.libsdl.app.SDLActivity;
import org.libsdl.app.SDLSurface;
public class HavenActivity extends SDLActivity {
    private EditText afUser;
    private EditText afPass;
    private FileObserver afObs;
    private boolean afPending;
    private static final int REQ_PICK = 7071;
    private static final int REQ_PERM = 7072;
    private int notifSeq = 1;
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
        return new String[] { "--haven-dir", dir.getPath(), "--haven-fonts", new File(dir, "fonts").getPath(), "--haven-scale", String.format(Locale.US, "%.3f", d < 1f ? 1f : d), "--haven-fscale", String.format(Locale.US, "%.3f", fs), "--haven-emoji", emj.exists() ? emj.getPath() : "", "--haven-mobile" };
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
        super.onActivityResult(req, res, data);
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
        if (afObs != null) { afObs.stopWatching(); afObs = null; }
        super.onDestroy();
    }
}
