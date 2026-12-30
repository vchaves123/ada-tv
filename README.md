# Text mode object library (Ada)

Written from scratch, following the public Turbo Vision model.

Current version: 0.1.  See [CHANGELOG.md](CHANGELOG.md).

New here? Start with the [quick start](docs/QUICKSTART.md); one complete program per widget
is in `examples/`.

## Build and run

    gprbuild -p -P tv.gpr
    ./bin/demo

Requires GNAT, gprbuild and the ncurses development files (`ncurses-devel` on AlmaLinux).
The screen is drawn with curses; a UTF-8 terminal gives line drawing and accents, and
mouse reports are read in SGR format.

### NetBSD

pkgsrc has GNAT (`gcc14-gnat`) but no gprbuild for NetBSD 11.1, so build with `gnatmake`:

    pkgin install gcc14-gnat
    export PATH=/usr/pkg/gcc14-gnat/bin:$PATH
    mkdir -p obj bin
    gcc -c -Wall -Wextra -g src/backend/curses/screen.c -o obj/screen.o
    gnatmake -gnat2012 -gnatW8 -gnatwa -gnata -g -D obj -aIsrc -aIsrc/backend/curses \
        -aIdemo demo/demo.adb -o bin/demo -largs $PWD/obj/screen.o -lcurses -lterminfo
    env LANG=C.UTF-8 ./bin/demo

NetBSD starts without a UTF-8 locale.  Set `LANG=C.UTF-8` in a terminal or SSH session;
without it, frames are drawn with `+`, `-` and `|`.  The console needs no setting.

## NetBSD console (VGA)

On a wscons screen the program adapts by itself:

- **Console cursor:** the kernel leaves a cell inverted where its hidden cursor was.  The
  program moves it to the bottom right corner, where one dark cell shows.
- **Mouse:** read from `/dev/wsmouse`, which needs root.  If the device is in use, as when
  the X server runs (`xdm`), the program goes on with the keyboard only.
- **Characters:** the console takes no UTF-8.  Frames are single lines, the close box is
  `#`, the scroll arrows are `^` and `v`, and letters missing from the console font lose
  their accent.
- **Keyboard:** while the program runs, Alt+letter is made to send an escape prefix, and
  Shift+Tab is given a code of its own.  Both are restored on exit.  Shift+Tab is only
  changed when there is a single keyboard; if the program is killed, the change stays
  until the next boot.

## API reference

Open `docs/api/index.html`.  It is generated from the comments in `src/*.ads`; after
changing a specification, run:

    gprbuild -p -P tools/docgen.gpr
    ./bin/tools/docgen src docs/api

## Keys

F2 new machine, F3 tree, F4 job with a progress bar and a log, F10 menu, F6 next window, Tab/Shift-Tab change field,
Alt+letter triggers a shortcut, Enter/Esc confirm or cancel the dialog, Alt-X exits.

Tab moves between controls; inside check boxes and radio buttons the arrows move and
Space marks.  The focused item or button is highlighted.

A window zooms with F5 or its `[▲]` box, and is resized by dragging its bottom right
corner.  F8 moves and resizes it with the keyboard: arrows change, Tab swaps move and
size, Enter keeps and Esc undoes.  Dialogs only move and close.

In a menu, the arrows move, Enter or Right opens a submenu, Left or Esc goes back one
level and F10 closes it.  With the mouse, a click opens or chooses and a click outside
closes everything.

| Control  | Keys                                                                    |
|----------|-------------------------------------------------------------------------|
| TListBox | arrows, PgUp, PgDn, Home, End; Space marks (multiple selection)         |
| TOutline | the same moves; Right or `+` opens, Left or `-` closes (Left again goes |
|          | to the parent), Enter opens or closes; on a leaf, Enter goes to OK      |

Mouse: a click marks an item of a multiple selection list and opens or closes a node on
its `+`/`-`.  The wheel scrolls the list or tree under the pointer.  On the scroll bar,
`▲`/`▼` move one item, a click on the track jumps, and `■` can be dragged.

## Work in the background

The screen never waits for the program: `Run` draws and reads the keyboard in a task of its
own, and `OnCommand` runs in the caller.  So:

- a handler changes views already on screen through procedures (`SetText`, `SetData`,
  `AddItem`...), which lock by themselves; `Lock` and `Unlock` group several changes so
  that they appear at once
  ([details](docs/design/locking-accessors.md));
- other tasks send commands with `PostCommand` and show text in a `TTerminal`, which follows
  the end until you scroll up (arrows, PgUp, PgDn, Home, End, wheel and scroll bar);
- `Idle` can be overridden for periodic work.

`examples/tail.adb` follows a file.  Details in
[docs/design/background-work.md](docs/design/background-work.md).

## Objects

| Turbo Vision             | Here                                   |
|--------------------------|----------------------------------------|
| TView, TGroup, TWindow   | Views                                  |
| TDialog                  | Dialogs                                |
| TStaticText, TButton     | Dialogs                                |
| TInputLine, TListBox     | Dialogs                                |
| TCheckBoxes              | Dialogs (up to 30 items)               |
| TRadioButtons            | Dialogs                                |
| TOutline, TNode          | Outline                                |
| TMenuBar, TStatusLine    | Menus                                  |
| TTerminal                | Terminals                              |
| TProgressBar (our own)   | Progress_Bars                          |
| MessageBox, InputBox     | Msg_Box                                |
| TDeskTop, TApplication   | App                                    |

## Not there yet

Separate TScrollBar and TScroller, editor/memo, THistory, right mouse button, combo box.  The full comparison
with Turbo Vision and the order of work are in [docs/ROADMAP.md](docs/ROADMAP.md).

## Tested

- Linux: AlmaLinux 9.9, x86_64, GNAT 11.5, gprbuild.
- NetBSD 11.1, amd64, GNAT 14.3, gnatmake.

On both it builds without warnings and the demo was exercised inside tmux, with simulated
keyboard and mouse (including wheel, scroll bar drag and terminal resize).  The programs
in `examples/` also build.  The demo was also used by hand on the VGA console of a NetBSD
virtual machine, with mouse and keyboard, and over SSH.  It was not tried on a serial line.

## Distribution and license

See [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md) to ship programs built with the library.
ada-tv is licensed under the [Apache License 2.0](LICENSE).
