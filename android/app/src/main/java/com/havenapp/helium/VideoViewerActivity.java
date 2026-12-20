package com.havenapp.helium;
import android.app.Activity;
import android.app.PictureInPictureParams;
import android.graphics.Color;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.util.Rational;
import android.view.Gravity;
import android.view.ViewGroup;
import android.widget.FrameLayout;
import android.widget.MediaController;
import android.widget.VideoView;
public class VideoViewerActivity extends Activity {
    private VideoView vv;
    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        String url = getIntent() != null ? getIntent().getStringExtra("url") : null;
        if (url == null || (!url.startsWith("http://") && !url.startsWith("https://"))) { finish(); return; }
        FrameLayout root = new FrameLayout(this);
        root.setBackgroundColor(Color.BLACK);
        vv = new VideoView(this);
        FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT);
        lp.gravity = Gravity.CENTER;
        root.addView(vv, lp);
        setContentView(root);
        MediaController mc = new MediaController(this);
        mc.setAnchorView(vv);
        vv.setMediaController(mc);
        vv.setVideoURI(Uri.parse(url));
        vv.setOnPreparedListener(mp -> vv.start());
        vv.setOnErrorListener((mp, w, e) -> { finish(); return true; });
        vv.setOnCompletionListener(mp -> finish());
    }
    @Override protected void onUserLeaveHint() {
        super.onUserLeaveHint();
        if (Build.VERSION.SDK_INT >= 26 && vv != null && vv.isPlaying()) {
            try { enterPictureInPictureMode(new PictureInPictureParams.Builder().setAspectRatio(new Rational(16, 9)).build()); } catch (Throwable ignored) {}
        }
    }
}
