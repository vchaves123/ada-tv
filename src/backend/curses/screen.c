/* Screen, keyboard and mouse through curses (ncursesw on Linux, the native
   curses on NetBSD).  drivers.adb is the only caller.

   curses only draws.  Keys are read here and matched against the terminal
   database: NetBSD curses keeps a lone Esc until another key arrives, and
   with keypad() off its non blocking read waits.

   The mouse comes as xterm sequences on a terminal and, on a NetBSD wscons
   console, from /dev/wsmouse.  If that device is in use the program runs with
   the keyboard only. */
#define _XOPEN_SOURCE_EXTENDED 1
#define _DEFAULT_SOURCE
#define _NETBSD_SOURCE
#ifndef __NetBSD__
#define NCURSES_WIDECHAR 1
#endif
#include <curses.h>
#include <fcntl.h>
#include <langinfo.h>
#include <locale.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>
#include <wchar.h>

#ifdef __NetBSD__
#include <dev/wscons/wsconsio.h>
#include <dev/wscons/wsksymdef.h>
#endif

/* The order of TEventKind and TKey in drivers.ads. */
enum { EV_NONE, EV_KEY, EV_MOUSE_DOWN, EV_MOUSE_MOVE, EV_MOUSE_UP, EV_WHEEL,
       EV_RESIZE = 7, EV_CLOSED = -1 };
enum { KB_CHAR, KB_ENTER, KB_ESC, KB_TAB, KB_SHIFT_TAB, KB_BACK, KB_DEL,
       KB_UP, KB_DOWN, KB_LEFT, KB_RIGHT, KB_HOME, KB_END, KB_PGUP, KB_PGDN,
       KB_F1 };
/* after KB_F10 and kbNoKey */
enum { KB_CTRL = KB_F1 + 11 };

/* Same layout as TRaw in drivers.adb. */
struct tv_event {
    int kind, key, ch, alt, x, y, wheel, right;
};

#define ESC_WAIT_MS   50        /* how long a key may follow ESC */

/* from the terminal database library; term.h defines too many names */
extern char *tigetstr(const char *);
extern int putp(const char *);

/* What the terminal sends for each key, according to the database. */
static const struct { const char *cap; int key; } capabilities[] = {
    { "kcuu1", KB_UP },   { "kcud1", KB_DOWN },  { "kcub1", KB_LEFT },
    { "kcuf1", KB_RIGHT }, { "khome", KB_HOME }, { "kend", KB_END },
    { "kpp", KB_PGUP },   { "knp", KB_PGDN },    { "kdch1", KB_DEL },
    { "kcbt", KB_SHIFT_TAB },
    { "kf1", KB_F1 },     { "kf2", KB_F1 + 1 },  { "kf3", KB_F1 + 2 },
    { "kf4", KB_F1 + 3 }, { "kf5", KB_F1 + 4 },  { "kf6", KB_F1 + 5 },
    { "kf7", KB_F1 + 6 }, { "kf8", KB_F1 + 7 },  { "kf9", KB_F1 + 8 },
    { "kf10", KB_F1 + 9 }
};

static void send_capability(const char *name)
{
    char *s = tigetstr(name);
    if (s != NULL && s != (char *)-1)
        putp(s);
}

static int active;
static int wake_pipe[2] = { -1, -1 };
static int unicode;             /* the terminal takes UTF-8 */
static int console;             /* a wscons screen: Latin-1 and VT100 lines */
#define SHIFT_TAB_CODE 34       /* the console sends ESC [ 34 ~ for F20 */
/* NetBSD curses loses the colors when it turns bold or reverse off and the next
   cell has the same pair: it resets the terminal and does not send them again.
   So bright and normal text never share a pair, and the console pointer is
   drawn by swapping colors, not in reverse video, with pairs of its own.  So is
   the underlined cell of the text cursor. */
enum { PLAIN, POINTER, CURSOR };       /* the kinds of cell */
static short pairs[3][16][16];
static int next_pair = 1;
static int cursor_x = -1, cursor_y;     /* text cursor; x < 0 is hidden */
static int stale_cursor;        /* see park_cursor */

/* What was drawn, to show the pointer over it and to take it away again. */
#define SHADOW_W 512
#define SHADOW_H 256
static struct shade { int ch; unsigned char fg, bg; } shadow[SHADOW_H][SHADOW_W];

/* Console mouse */
static int mouse_fd = -1;
static int pointer_x, pointer_y, pointer_shown;
#ifdef __NetBSD__
static int move_x, move_y;      /* motion not yet worth a cell */
static int button_down;
static struct wsmouse_calibcoords calib;
static kbd_t old_encoding;
static int encoding_changed;
#define KEYCODES 512
static struct wscons_keymap old_map[KEYCODES];
static unsigned map_length;     /* not 0 while the key map is changed */
#define COUNTS_PER_COLUMN 8
#define COUNTS_PER_ROW    16
#endif

/* The NetBSD console has its own rules: it does not read UTF-8 and, unless the
   keyboard says "metaesc", sends Alt+letter as an accented character. */
#ifdef __NetBSD__
/* Setting the key map through the console changes every keyboard, so it is only
   safe with one: two may number their keys differently. */
static int single_keyboard(void)
{
    struct wsmux_device_list list;
    int fd, i, n = 0;

    fd = open("/dev/wsmuxctl1", O_WRONLY);      /* the keyboards of the display */
    if (fd < 0)
        return 0;
    if (ioctl(fd, WSMUXIO_LIST_DEVICES, &list) == 0)
        for (i = 0; i < list.ndevices; i++)
            n += list.devices[i].type == WSMUX_KBD;
    close(fd);
    return n == 1;
}

/* The console sends the same byte for Tab and Shift+Tab, so give the shifted
   key something else.  Without this Tab still goes round the controls. */
static void map_shift_tab(void)
{
    static struct wscons_keymap map[KEYCODES];
    struct wskbd_map_data data;
    unsigned i, found = 0;

    map_length = 0;
    if (!single_keyboard())
        return;
    data.maplen = KEYCODES;
    data.map = old_map;
    if (ioctl(0, WSKBDIO_GETMAP, &data) != 0 || data.maplen > KEYCODES)
        return;
    memcpy(map, old_map, data.maplen * sizeof map[0]);
    for (i = 0; i < data.maplen; i++)
        if (map[i].group1[0] == KS_Tab) {
            map[i].group1[1] = KS_f20;
            found = 1;
        }
    data.map = map;
    if (found && ioctl(0, WSKBDIO_SETMAP, &data) == 0)
        map_length = data.maplen;
}
#endif

static void open_console(void)
{
    console = 0;
#ifdef __NetBSD__
    int type;
    kbd_t encoding;

    /* only a wscons screen has a display type */
    if (ioctl(0, WSDISPLAYIO_GTYPE, &type) != 0)
        return;
    console = 1;
    if (ioctl(0, WSKBDIO_GETENCODING, &old_encoding) == 0) {
        encoding = old_encoding | KB_METAESC;
        encoding_changed = ioctl(0, WSKBDIO_SETENCODING, &encoding) == 0;
    }
    map_shift_tab();
#endif
}

static void close_console(void)
{
#ifdef __NetBSD__
    if (encoding_changed)
        ioctl(0, WSKBDIO_SETENCODING, &old_encoding);
    encoding_changed = 0;
    if (map_length != 0) {
        struct wskbd_map_data data;
        data.maplen = map_length;
        data.map = old_map;
        ioctl(0, WSKBDIO_SETMAP, &data);
        map_length = 0;
    }
#endif
}

static void terminal_mouse(int on)
{
    const char *s = on ? "\033[?1002h\033[?1006h" : "\033[?1006l\033[?1002l";
    fflush(stdout);
    if (write(1, s, strlen(s)) < 0) { /* nothing to do */ }
}

void tv_restore(void)
{
    if (!active)
        return;
    active = 0;
    terminal_mouse(0);
    send_capability("rmkx");
    endwin();
    close_console();
    if (mouse_fd >= 0) {
        close(mouse_fd);
        mouse_fd = -1;
    }
}

static void open_console_mouse(void)
{
#ifdef __NetBSD__
    pointer_shown = 0;
    button_down = 0;
    if (!console)
        return;
    mouse_fd = open("/dev/wsmouse", O_RDONLY | O_NONBLOCK);
    if (mouse_fd < 0)
        return;                 /* in use or not allowed: keyboard only */
    if (ioctl(mouse_fd, WSMOUSEIO_GCALIBCOORDS, &calib) != 0)
        memset(&calib, 0, sizeof calib);
    pointer_x = COLS / 2;
    pointer_y = LINES / 2;
#endif
}

int tv_start(void)
{
    static int registered;

    if (!isatty(0) || !isatty(1))
        return -1;
    open_console();
    if (!console || setlocale(LC_CTYPE, "en_US.ISO8859-1") == NULL)
        setlocale(LC_CTYPE, "");
    unicode = !console && strcmp(nl_langinfo(CODESET), "UTF-8") == 0;
    if (newterm(NULL, stdout, stdin) == NULL) {
        close_console();
        return -1;
    }
    active = 1;
    stale_cursor = console;
    raw();
    noecho();
    nonl();
    curs_set(0);
    cursor_x = -1;
    if (has_colors())
        start_color();
    memset(pairs, 0, sizeof pairs);
    memset(shadow, 0, sizeof shadow);
    next_pair = 1;
    refresh();
    send_capability("smkx");     /* the sequences in the database */
    terminal_mouse(1);
    open_console_mouse();
    if (wake_pipe[0] < 0 && pipe(wake_pipe) == 0) {
        fcntl(wake_pipe[0], F_SETFL, O_NONBLOCK);
        fcntl(wake_pipe[1], F_SETFL, O_NONBLOCK);
    }
    if (!registered) {
        registered = 1;
        atexit(tv_restore);
    }
    return 0;
}

void tv_size(int *w, int *h)
{
    *w = getmaxx(stdscr) > 0 ? getmaxx(stdscr) : 80;
    *h = getmaxy(stdscr) > 0 ? getmaxy(stdscr) : 24;
}

/* Attributes for one of the sixteen colors on whatever the terminal has. */
static void colors(int fg, int bg, int pointer, attr_t *attr, short *pair)
{
    int f = fg, b = bg;         /* the pair belongs to the colors asked for */

    *attr = A_NORMAL;
    *pair = 0;
    if (!has_colors() || COLORS < 8) {
        /* monochrome: light backgrounds are reversed, the rest is normal */
        if (bg == 7 || bg == 15 || bg == 6)
            *attr = A_REVERSE;
        else if (fg >= 9 || bg == 2)
            *attr = A_BOLD;
        return;
    }
    if (COLORS < 16) {
        if (fg >= 8) {
            fg -= 8;
            *attr = A_BOLD;
        }
        bg %= 8;
    }
    if (f == 7 && b == 0)
        return;                 /* pair 0 */
    if (pairs[pointer][f][b] == 0 && next_pair < COLOR_PAIRS) {
        init_pair((short)next_pair, (short)fg, (short)bg);
        pairs[pointer][f][b] = (short)next_pair++;
    }
    *pair = pairs[pointer][f][b];
}

/* Used when the terminal cannot show the character. */
static int plain(int c)
{
    switch (c) {
    case 0x2500: case 0x2550: return '-';
    case 0x2502: case 0x2551: return '|';
    case 0x250C: case 0x2510: case 0x2514: case 0x2518: case 0x251C: case 0x2524:
    case 0x2554: case 0x2557: case 0x255A: case 0x255D: return '+';
    case 0x2591: case 0x2580: case 0x2584: case 0x258C: case 0x2590: return ' ';
    case 0x25A0: return '#';
    case 0x25B2: return '^';
    case 0x25BC: return 'v';
    case 0x25BA: return '>';
    case 0x25C4: return '<';
    case 0x2022: return '*';
    default:     return c < 127 ? c : '?';
    }
}

/* The VT100 line drawing character for a box or shade, 0 if there is none.
   The console has no double lines: frames are told apart by color. */
static chtype line_drawing(int c)
{
    switch (c) {
    case 0x2500: case 0x2550: return ACS_HLINE;
    case 0x2502: case 0x2551: return ACS_VLINE;
    case 0x250C: case 0x2554: return ACS_ULCORNER;
    case 0x2510: case 0x2557: return ACS_URCORNER;
    case 0x2514: case 0x255A: return ACS_LLCORNER;
    case 0x2518: case 0x255D: return ACS_LRCORNER;
    case 0x251C:              return ACS_LTEE;
    case 0x2524:              return ACS_RTEE;
    case 0x2591:              return ACS_CKBOARD;
    case 0x2022:              return ACS_BULLET;
    default:                  return 0;
    }
}

/* Latin-1 letters the console font lacks, shown without their accent. */
static int console_letter(int c)
{
    static const char folded[] =    /* from U+00C0 */
        "AAAA\0\0\0\0E\0EEIIIIDNOOOOOx0UUU\0YTs"
        "\0\0\0a\0\0\0\0\0\0\0\0\0\0\0\0d\0\0\0\0o\0\0o\0\0\0\0yty";
    if (c >= 0xC0 && c <= 0xFF && folded[c - 0xC0] != 0)
        return (unsigned char)folded[c - 0xC0];
    return c <= 0xFF ? c : plain(c);
}

static void draw(int x, int y, int ch, int fg, int bg, int pointer)
{
    wchar_t text[2] = { 0, 0 };
    cchar_t cell;
    attr_t attr;
    short pair;

    if (console && (ch == 0x25B2 || ch == 0x25BC) && !pointer)
        fg = bg == 7 || bg == 15 ? 0 : 15;  /* thin '^' and 'v' */
    colors(fg, bg, pointer, &attr, &pair);
    if (pointer == CURSOR)
        attr |= A_UNDERLINE;
    if (console) {
        chtype line = line_drawing(ch);
        if (line != 0) {
            mvaddch(y, x, line | attr | COLOR_PAIR(pair));
            return;
        }
    }
    text[0] = (wchar_t)(console ? console_letter(ch) : unicode ? ch : plain(ch));
    if (setcchar(&cell, text, attr, pair, NULL) == OK)
        mvadd_wch(y, x, &cell);
}

void tv_put(int x, int y, int ch, int fg, int bg)
{
    if (x >= 0 && x < SHADOW_W && y >= 0 && y < SHADOW_H) {
        shadow[y][x].ch = ch;
        shadow[y][x].fg = (unsigned char)fg;
        shadow[y][x].bg = (unsigned char)bg;
    }
    draw(x, y, ch, fg, bg, 0);
}

/* The text cursor: the cell underlined, or as it was. */
static void draw_cursor(int x, int y, int on)
{
    const struct shade *s;

    if (x >= SHADOW_W || y >= SHADOW_H || x >= COLS || y >= LINES)
        return;
    s = &shadow[y][x];
    draw(x, y, s->ch, s->fg, s->bg, on ? CURSOR : PLAIN);
}

/* The cell at x, y with its colors swapped, or as it was: the console pointer. */
static void draw_swapped(int x, int y, int on)
{
    const struct shade *s;
    int fg, bg;

    if (x >= SHADOW_W || y >= SHADOW_H || x >= COLS || y >= LINES)
        return;
    s = &shadow[y][x];
    if (!on) {
        draw(x, y, s->ch, s->fg, s->bg, PLAIN);
        return;
    }
    fg = s->bg % 8;             /* never bright: bold would need a reset */
    bg = s->fg % 8;
    if (fg == bg)
        fg = bg == 0 ? 7 : 0;
    draw(x, y, s->ch, fg, bg, POINTER);
}

/* The text cursor of the next refresh; x < 0 hides it. */
void tv_cursor(int x, int y)
{
    cursor_x = x;
    cursor_y = y;
}


/* The NetBSD console leaves inverted the cell where its cursor was when it was
   hidden: at first, wherever the shell had it.  Show it in the bottom right
   corner and hide it there, so that the mark ends up out of the way. */
static void park_cursor(void)
{
    move(LINES - 1, COLS - 1);
    refresh();
    curs_set(1);
    curs_set(0);
    refresh();
}

/* The text cursor and the console pointer are drawn as cells, not with the
   terminal cursor, which looks different on each terminal. */
void tv_refresh(void)
{
    int pointer = mouse_fd >= 0 && pointer_shown;
    int cursor = cursor_x >= 0;

    if (stale_cursor) {
        stale_cursor = 0;
        refresh();
        park_cursor();
    }
    if (cursor)
        draw_cursor(cursor_x, cursor_y, 1);
    if (pointer)
        draw_swapped(pointer_x, pointer_y, 1);
    if (console)
        move(LINES - 1, COLS - 1);          /* after all the drawing */
    refresh();
    if (cursor)
        draw_cursor(cursor_x, cursor_y, 0);
    if (pointer)
        draw_swapped(pointer_x, pointer_y, 0);
}

/* Callable from any thread.  A full pipe already wakes, so errors do not matter. */
void tv_wake(void)
{
    if (wake_pipe[1] >= 0 && write(wake_pipe[1], "", 1) < 0) { /* nothing to do */ }
}

static int key(struct tv_event *e, int code)
{
    e->kind = EV_KEY;
    e->key = code;
    return 1;
}

/* One byte from the keyboard, waiting up to ms: -1 if none comes. */
static int next_byte(int ms)
{
    struct pollfd p = { 0, POLLIN, 0 };
    unsigned char c;

    if (poll(&p, 1, ms) <= 0 || read(0, &c, 1) != 1)
        return -1;
    return c;
}

/* Next byte of a sequence. */
static int follower(void)
{
    return next_byte(ESC_WAIT_MS);
}

/* The rest of "ESC [ < b;x;y M|m". */
static int sgr_mouse(struct tv_event *e)
{
    int p[3] = { 0, 0, 0 };
    int n = 0, c;

    for (;;) {
        c = follower();
        if (c >= '0' && c <= '9') {
            if (p[n] < 100000)
                p[n] = p[n] * 10 + c - '0';
        } else if (c == ';') {
            if (n < 2)
                n++;
        } else
            break;
    }
    if (c != 'M' && c != 'm')
        return 0;
    e->x = p[1] - 1;
    e->y = p[2] - 1;
    if (p[0] >= 64 && p[0] < 96 && p[0] % 4 <= 1 && c == 'M') {
        e->kind = EV_WHEEL;     /* 64 is up and 65 down */
        e->wheel = p[0] % 4 == 0 ? -1 : 1;
        return 1;
    }
    if (p[0] == 2 && c == 'M') {
        e->kind = EV_MOUSE_DOWN;    /* the right button only says it went down */
        e->right = 1;
        return 1;
    }
    if (p[0] % 4 != 0 || p[0] >= 64)
        return 0;               /* left button, else */
    e->kind = c == 'm' ? EV_MOUSE_UP
              : (p[0] / 32) % 2 == 1 ? EV_MOUSE_MOVE : EV_MOUSE_DOWN;
    return 1;
}

/* A sequence "ESC [ ..." or "ESC O ...": the database first, then the usual
   forms, as some terminals do not send what their entry says. */
static int sequence(struct tv_event *e, int intro)
{
    char seq[16] = { 27, (char)intro, 0 };
    int len = 2, c, n = 0;
    size_t i;

    c = follower();
    if (intro == '[' && c == '<')
        return sgr_mouse(e);
    if (c < 0) {                /* just Alt+[ or Alt+O */
        e->alt = 1;
        e->ch = intro;
        return key(e, KB_CHAR);
    }
    for (;;) {
        if (len < (int)sizeof seq - 1)
            seq[len++] = (char)c;
        if (c < '0' || c > '?')     /* not a parameter: the end */
            break;
        if (c >= '0' && c <= '9' && n < 1000)
            n = n * 10 + c - '0';
        c = follower();
        if (c < 0)
            return 0;
    }
    seq[len] = 0;
    for (i = 0; i < sizeof capabilities / sizeof capabilities[0]; i++) {
        const char *s = tigetstr(capabilities[i].cap);
        if (s != NULL && s != (char *)-1 && strcmp(s, seq) == 0)
            return key(e, capabilities[i].key);
    }
    if (console && c == '~' && n == SHIFT_TAB_CODE)
        return key(e, KB_SHIFT_TAB);
    switch (c) {
    case 'A': return key(e, KB_UP);
    case 'B': return key(e, KB_DOWN);
    case 'C': return key(e, KB_RIGHT);
    case 'D': return key(e, KB_LEFT);
    case 'H': return key(e, KB_HOME);
    case 'F': return key(e, KB_END);
    case 'Z': return key(e, KB_SHIFT_TAB);
    case 'P': case 'Q': case 'R': case 'S':
        return key(e, KB_F1 + c - 'P');
    case '~':
        switch (n) {
        case 1: case 7: return key(e, KB_HOME);
        case 3:         return key(e, KB_DEL);
        case 4: case 8: return key(e, KB_END);
        case 5:         return key(e, KB_PGUP);
        case 6:         return key(e, KB_PGDN);
        case 11: case 12: case 13: case 14: return key(e, KB_F1 + n - 11);
        case 15:        return key(e, KB_F1 + 4);
        case 17: case 18: case 19: case 20: case 21:
            return key(e, KB_F1 + 5 + n - 17);
        }
    }
    return 0;
}

/* The character that starts with this byte, -1 if it is not valid. */
static int character(int first)
{
    int extra, v, c;

    if (!unicode || first < 128)
        return first;
    if ((first & 0xE0) == 0xC0) {
        extra = 1; v = first & 0x1F;
    } else if ((first & 0xF0) == 0xE0) {
        extra = 2; v = first & 0x0F;
    } else if ((first & 0xF8) == 0xF0) {
        extra = 3; v = first & 0x07;
    } else
        return -1;
    while (extra-- > 0) {
        c = follower();
        if (c < 0 || (c & 0xC0) != 0x80)
            return -1;
        v = v * 64 + (c & 0x3F);
    }
    return v > 0x10FFFF ? -1 : v;
}

/* The key or terminal mouse event that starts with byte c: 1 filled, 0 ignored. */
static int keyboard(struct tv_event *e, int c)
{
    int next;

    switch (c) {
    case 13: case 10: return key(e, KB_ENTER);
    case 9:           return key(e, KB_TAB);
    case 8: case 127: return key(e, KB_BACK);
    case 27:
        next = follower();
        if (next < 0)
            return key(e, KB_ESC);
        if (next == '[' || next == 'O')
            return sequence(e, next);
        e->alt = 1;             /* Alt+letter, or Esc then the letter */
        c = next;
        break;
    }
    c = character(c);
    if (c > 0 && c <= 26) {     /* Ctrl and a letter */
        e->ch = 'a' + c - 1;
        return key(e, KB_CTRL);
    }
    if (c < 32)
        return 0;
    e->ch = c;
    return key(e, KB_CHAR);
}

/* curses resizes its windows only when it reads, so do it here.  NetBSD changes
   LINES and COLS before that, so compare with the window. */
static int resized(struct tv_event *e)
{
    struct winsize ws;

    if (ioctl(1, TIOCGWINSZ, &ws) != 0 || ws.ws_col == 0 || ws.ws_row == 0
        || (ws.ws_col == getmaxx(stdscr) && ws.ws_row == getmaxy(stdscr)))
        return 0;
    resizeterm(ws.ws_row, ws.ws_col);
    clearok(curscr, TRUE);
    stale_cursor = console;
    e->kind = EV_RESIZE;
    return 1;
}

#ifdef __NetBSD__
static int clamp(int v, int max)
{
    return v < 0 ? 0 : v >= max ? max - 1 : v;
}

/* One event of the console mouse: 1 filled, 0 ignored, -1 nothing to read. */
static int console_mouse(struct tv_event *e)
{
    struct wscons_event w;
    int x = pointer_x, y = pointer_y;

    if (mouse_fd < 0 || read(mouse_fd, &w, sizeof w) != sizeof w)
        return -1;
    switch (w.type) {
    case WSCONS_EVENT_MOUSE_DELTA_X:
        move_x += w.value;
        x += move_x / COUNTS_PER_COLUMN;
        move_x %= COUNTS_PER_COLUMN;
        break;
    case WSCONS_EVENT_MOUSE_DELTA_Y:
        move_y -= w.value;      /* up is positive */
        y += move_y / COUNTS_PER_ROW;
        move_y %= COUNTS_PER_ROW;
        break;
    case WSCONS_EVENT_MOUSE_ABSOLUTE_X: /* tablets, virtual machines */
        if (calib.maxx > calib.minx)
            x = (int)((long long)(w.value - calib.minx) * COLS
                      / (calib.maxx - calib.minx + 1));
        break;
    case WSCONS_EVENT_MOUSE_ABSOLUTE_Y:
        if (calib.maxy > calib.miny)
            y = (int)((long long)(w.value - calib.miny) * LINES
                      / (calib.maxy - calib.miny + 1));
        break;
    case WSCONS_EVENT_MOUSE_DELTA_Z:
        e->kind = EV_WHEEL;
        e->wheel = w.value < 0 ? -1 : 1;
        e->x = pointer_x;
        e->y = pointer_y;
        return w.value != 0;
    case WSCONS_EVENT_MOUSE_DOWN:
    case WSCONS_EVENT_MOUSE_UP:
        if (w.value == 2 && w.type == WSCONS_EVENT_MOUSE_DOWN) {
            pointer_shown = 1;
            e->kind = EV_MOUSE_DOWN;
            e->right = 1;
            e->x = pointer_x;
            e->y = pointer_y;
            return 1;
        }
        if (w.value != 0)
            return 0;           /* left button only */
        button_down = w.type == WSCONS_EVENT_MOUSE_DOWN;
        pointer_shown = 1;
        e->kind = button_down ? EV_MOUSE_DOWN : EV_MOUSE_UP;
        e->x = pointer_x;
        e->y = pointer_y;
        return 1;
    default:
        return 0;
    }
    x = clamp(x, COLS);
    y = clamp(y, LINES);
    if (x == pointer_x && y == pointer_y)
        return 0;
    pointer_x = x;
    pointer_y = y;
    pointer_shown = 1;
    tv_refresh();               /* the pointer moves even if nothing else does */
    if (!button_down)
        return 0;
    e->kind = EV_MOUSE_MOVE;
    e->x = x;
    e->y = y;
    return 1;
}
#else
static int console_mouse(struct tv_event *e)
{
    (void)e;
    return -1;
}
#endif

/* The next event, waiting up to ms.  EV_NONE after a tv_wake or a timeout. */
void tv_event(struct tv_event *e, int ms)
{
    struct pollfd p[3];
    char drop[64];
    int waited = 0, c, r;

    for (;;) {
        memset(e, 0, sizeof *e);
        if (resized(e))
            return;
        r = console_mouse(e);
        if (r == 1)
            return;
        if (r == 0)
            continue;
        p[0].fd = 0;            p[0].events = POLLIN; p[0].revents = 0;
        p[1].fd = wake_pipe[0]; p[1].events = POLLIN; p[1].revents = 0;
        p[2].fd = mouse_fd;     p[2].events = POLLIN; p[2].revents = 0;
        r = poll(p, 3, waited ? 0 : ms);
        if (r > 0 && p[0].revents) {
            c = next_byte(0);
            if (c < 0) {
                e->kind = EV_CLOSED;
                return;
            }
            if (keyboard(e, c))
                return;
            continue;
        }
        if (r > 0 && p[1].revents)
            while (read(wake_pipe[0], drop, sizeof drop) > 0) { /* empty */ }
        if (waited || (r > 0 && p[1].revents))
            break;
        waited = 1;             /* a timeout, or a signal such as SIGWINCH */
    }
    memset(e, 0, sizeof *e);
}
