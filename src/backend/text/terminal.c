/* System-dependent part (POSIX: Linux, NetBSD, ...). */
#define _DEFAULT_SOURCE
#define _NETBSD_SOURCE
#include <poll.h>
#include <stdlib.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <unistd.h>

static struct termios original;
static int active;

void tv_restore(void)
{
    static const char reset[] = "\033[?1006l\033[?1002l\033[0m\033[?25h\033[?1049l";
    if (!active)
        return;
    active = 0;
    if (write(1, reset, sizeof reset - 1) < 0) { /* nothing to do */ }
    tcsetattr(0, TCSAFLUSH, &original);
}

int tv_raw(void)
{
    struct termios t;
    if (!isatty(0) || !isatty(1) || tcgetattr(0, &original) != 0)
        return -1;
    t = original;
    cfmakeraw(&t);
    if (tcsetattr(0, TCSAFLUSH, &t) != 0)
        return -1;
    active = 1;
    atexit(tv_restore);
    return 0;
}

void tv_size(int *w, int *h)
{
    struct winsize ws;
    if (ioctl(1, TIOCGWINSZ, &ws) == 0 && ws.ws_col > 0 && ws.ws_row > 0) {
        *w = ws.ws_col;
        *h = ws.ws_row;
    } else {
        *w = 80;
        *h = 24;
    }
}

/* byte read, -1 on timeout, -2 if the terminal closed */
int tv_read(int ms)
{
    struct pollfd p = { 0, POLLIN, 0 };
    unsigned char c;
    if (poll(&p, 1, ms) <= 0)
        return -1;
    return read(0, &c, 1) == 1 ? c : -2;
}

void tv_write(const char *s, int n)
{
    while (n > 0) {
        ssize_t k = write(1, s, (size_t)n);
        if (k <= 0)
            return;
        s += k;
        n -= (int)k;
    }
}
