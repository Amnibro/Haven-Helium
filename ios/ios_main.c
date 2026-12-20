#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <pthread.h>
#include <sys/stat.h>
#include <sys/event.h>
#include <CoreFoundation/CoreFoundation.h>
#include <CoreGraphics/CoreGraphics.h>
#include <CoreText/CoreText.h>
extern int SDL_main(int argc, char **argv);
extern int SDL_RunApp(int argc, char **argv, int (*fn)(int, char **), void *reserved);
extern void ios_bridge_start(const char *dir);
extern void ios_bridge_poll(void);
extern void ios_vault_init(void);
static char g_dir[1024];
static void render_cp(CTFontRef font, CGColorSpaceRef cs, int cp) {
	if (cp < 128 || cp > 0x10FFFF) return;
	char outp[1152], tmpp[1160];
	snprintf(outp, sizeof outp, "%s/emoji-cache/%d.rgba", g_dir, cp);
	struct stat st;
	if (stat(outp, &st) == 0 && st.st_size == 32 * 32 * 4) return;
	UniChar u16[4];
	int n = 0;
	if (cp <= 0xFFFF) { u16[n++] = (UniChar)cp; u16[n++] = 0xFE0F; }
	else { int v = cp - 0x10000; u16[n++] = (UniChar)(0xD800 + (v >> 10)); u16[n++] = (UniChar)(0xDC00 + (v & 0x3FF)); }
	unsigned char buf[32 * 32 * 4];
	memset(buf, 0, sizeof buf);
	CGContextRef ctx = CGBitmapContextCreate(buf, 32, 32, 8, 32 * 4, cs, kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
	if (!ctx) return;
	CFStringRef s = CFStringCreateWithCharacters(NULL, u16, n);
	CFTypeRef ks[1] = { kCTFontAttributeName };
	CFTypeRef vs[1] = { font };
	CFDictionaryRef at = CFDictionaryCreate(NULL, ks, vs, 1, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
	CFAttributedStringRef as = CFAttributedStringCreate(NULL, s, at);
	CTLineRef ln = CTLineCreateWithAttributedString(as);
	CGFloat asc = 0, desc = 0, lead = 0;
	double tw = CTLineGetTypographicBounds(ln, &asc, &desc, &lead);
	CGContextSetTextPosition(ctx, (32.0 - tw) * 0.5, (32.0 - (asc + desc)) * 0.5 + desc);
	CTLineDraw(ln, ctx);
	CFRelease(ln); CFRelease(as); CFRelease(at); CFRelease(s); CGContextRelease(ctx);
	for (int i = 0; i < 32 * 32 * 4; i += 4) {
		unsigned a = buf[i + 3];
		if (a > 0 && a < 255) {
			unsigned r = buf[i] * 255u / a, g = buf[i + 1] * 255u / a, b = buf[i + 2] * 255u / a;
			buf[i] = r > 255 ? 255 : (unsigned char)r;
			buf[i + 1] = g > 255 ? 255 : (unsigned char)g;
			buf[i + 2] = b > 255 ? 255 : (unsigned char)b;
		}
	}
	snprintf(tmpp, sizeof tmpp, "%s.tmp", outp);
	FILE *fp = fopen(tmpp, "wb");
	if (fp) { fwrite(buf, 1, sizeof buf, fp); fclose(fp); rename(tmpp, outp); }
}
static void drain_emoji_req(CTFontRef font, CGColorSpaceRef cs) {
	char reqp[1120], cdir[1120];
	snprintf(reqp, sizeof reqp, "%s/emoji-req", g_dir);
	FILE *fp = fopen(reqp, "rb");
	if (!fp) return;
	char line[64];
	int cps[128], cnt = 0;
	while (cnt < 128 && fgets(line, sizeof line, fp)) { int v = atoi(line); if (v >= 128) cps[cnt++] = v; }
	fclose(fp);
	unlink(reqp);
	if (cnt == 0) return;
	snprintf(cdir, sizeof cdir, "%s/emoji-cache", g_dir);
	mkdir(cdir, 0755);
	for (int i = 0; i < cnt; i++) render_cp(font, cs, cps[i]);
}
static void *emoji_angel(void *arg) {
	(void)arg;
	CTFontRef font = CTFontCreateWithName(CFSTR("AppleColorEmoji"), 24.0, NULL);
	CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
	if (!font || !cs) return NULL;
	int dfd = open(g_dir, O_EVTONLY);
	int kq = kqueue();
	if (dfd >= 0 && kq >= 0) {
		struct kevent ev;
		EV_SET(&ev, dfd, EVFILT_VNODE, EV_ADD | EV_CLEAR, NOTE_WRITE | NOTE_RENAME | NOTE_EXTEND, 0, NULL);
		kevent(kq, &ev, 1, NULL, 0, NULL);
		for (;;) {
			drain_emoji_req(font, cs);
			ios_bridge_poll();
			struct kevent out;
			struct timespec ts = { 2, 0 };
			kevent(kq, NULL, 0, &out, 1, &ts);
		}
	}
	return NULL;
}
int main(int argc, char **argv) {
	const char *h = getenv("HOME");
	char p[1024], r[1024];
	if (h) {
		snprintf(p, sizeof p, "%s/Library/Application Support", h); mkdir(p, 0755);
		snprintf(p, sizeof p, "%s/Library/Application Support/Haven", h); mkdir(p, 0755);
		snprintf(g_dir, sizeof g_dir, "%s", p);
		setenv("HAVEN_DATA", p, 1); setenv("HN_DIR", p, 1);
		setenv("XDG_CACHE_HOME", p, 1);
		snprintf(p, sizeof p, "%s/Library/Application Support/Haven/haven-out.txt", h);
		freopen(p, "w", stdout); freopen(p, "w", stderr); setvbuf(stdout, NULL, _IOLBF, 0);
		ios_bridge_start(g_dir);
		pthread_t th;
		if (pthread_create(&th, NULL, emoji_angel, NULL) == 0) pthread_detach(th);
	}
	CFURLRef u = CFBundleCopyResourcesDirectoryURL(CFBundleGetMainBundle());
	if (u && CFURLGetFileSystemRepresentation(u, 1, (UInt8 *)r, sizeof r)) {
		char s[1100];
		struct stat st;
		snprintf(s, sizeof s, "%s/fonts", r); setenv("HN_FONTS", s, 1);
		snprintf(s, sizeof s, "%s/certs/roots.pem", r);
		if (stat(s, &st) == 0 && st.st_size > 0) setenv("SSL_CERT_FILE", s, 1);
		else if (stat("/etc/ssl/cert.pem", &st) == 0 && st.st_size > 0) setenv("SSL_CERT_FILE", "/etc/ssl/cert.pem", 1);
	}
	if (u) CFRelease(u);
	setenv("HN_NO_CHMOD", "1", 1); setenv("HN_NO_FC", "1", 1); setenv("HN_MOBILE", "1", 1);
	ios_vault_init();
	return SDL_RunApp(argc, argv, SDL_main, NULL);
}
