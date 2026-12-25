#include <stdlib.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <fcntl.h>
#include <pthread.h>
#include <sys/stat.h>
#include <sys/event.h>
#include <malloc/malloc.h>
#include <CoreFoundation/CoreFoundation.h>
int mallopt(int key, int value) { (void)key; (void)value; return malloc_zone_pressure_relief(NULL, 0) > 0; }
extern int SDL_main(int argc, char **argv);
extern int SDL_RunApp(int argc, char **argv, int (*fn)(int, char **), void *reserved);
extern void ios_bridge_start(const char *dir);
extern void ios_bridge_poll(void);
extern void ios_carry(const char *dir);
extern void ios_vault_init(void);
extern void ios_push_key(void);
extern void ios_push_hooks(void);
static char g_dir[1024];
static void *request_angel(void *arg) {
	(void)arg;
	struct kevent ev, out;
	struct timespec ts = { 2, 0 };
	int dfd = open(g_dir, O_EVTONLY), kq = kqueue();
	if (dfd >= 0 && kq >= 0) { EV_SET(&ev, dfd, EVFILT_VNODE, EV_ADD | EV_CLEAR, NOTE_WRITE | NOTE_RENAME | NOTE_EXTEND, 0, NULL); kevent(kq, &ev, 1, NULL, 0, NULL); }
	for (;;) {
		ios_bridge_poll();
		if (kq >= 0) kevent(kq, NULL, 0, &out, 1, &ts);
		else sleep(1);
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
		if (pthread_create(&th, NULL, request_angel, NULL) == 0) pthread_detach(th);
	}
	CFURLRef u = CFBundleCopyResourcesDirectoryURL(CFBundleGetMainBundle());
	if (u && CFURLGetFileSystemRepresentation(u, 1, (UInt8 *)r, sizeof r)) {
		char s[1100];
		struct stat st;
		snprintf(s, sizeof s, "%s/fonts", r); setenv("HN_FONTS", s, 1);
		snprintf(s, sizeof s, "%s/certs/roots.pem", r);
		if (stat(s, &st) == 0 && st.st_size > 0) { snprintf(s, sizeof s, "%s/certs", r); setenv("SSL_CERT_DIR", s, 1); }
		else if (stat("/etc/ssl/cert.pem", &st) == 0 && st.st_size > 0) setenv("SSL_CERT_FILE", "/etc/ssl/cert.pem", 1);
	}
	if (u) CFRelease(u);
	setenv("HN_NO_CHMOD", "1", 1); setenv("HN_NO_FC", "1", 1); setenv("HN_MOBILE", "1", 1);
	ios_vault_init();
	if (g_dir[0]) ios_carry(g_dir);
	ios_push_key();
	ios_push_hooks();
	return SDL_RunApp(argc, argv, SDL_main, NULL);
}
