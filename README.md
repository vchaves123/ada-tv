# Text mode object library (Ada)

Written from scratch, following the public Turbo Vision model.

Current version: 0.1.  See [CHANGELOG.md](CHANGELOG.md).

New here? Start with the [quick start](docs/QUICKSTART.md); one complete program per widget
is in `examples/`.

## Build and run

    gprbuild -p -P tv.gpr
    ./bin/text/demo

Requires GNAT, gprbuild and a UTF-8 terminal with mouse support (SGR format).

### NetBSD

pkgsrc has GNAT (`gcc14-gnat`) but no gprbuild for NetBSD 11.1, so build with `gnatmake`:

    pkgin install gcc14-gnat
    export PATH=/usr/pkg/gcc14-gnat/bin:$PATH
    mkdir -p obj/text bin/text
    gcc -c -Wall -Wextra -g src/backend/text/terminal.c -o obj/text/terminal.o
    gnatmake -gnat2012 -gnatW8 -gnatwa -gnata -g -D obj/text -aIsrc -aIsrc/backend/text \
        -aIdemo demo/demo.adb -o bin/text/demo -largs $PWD/obj/text/terminal.o
    ./bin/text/demo

## API reference

Open `docs/api/index.html`.  It is generated from the comments in `src/*.ads`; after
changing a specification, run:

    gprbuild -p -P tools/docgen.gpr
    ./bin/tools/docgen src docs/api

## Keys

F2 new machine, F3 tree, F10 menu, F6 next window, Tab/Shift-Tab change field,
Alt+letter triggers a shortcut, Enter/Esc confirm or cancel the dialog, Alt-X exits.

Tab moves between controls; inside check boxes and radio buttons the arrows move and
Space marks.  The focused item or button is highlighted.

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
| TDeskTop, TApplication   | App                                    |

## Not there yet

Separate TScrollBar and TScroller, editor/memo, THistory,
window resizing, right mouse button, combo box, graphical backend.

## Tested

- Linux: AlmaLinux 9.9, x86_64, GNAT 11.5, gprbuild.
- NetBSD 11.1, amd64, GNAT 14.3, gnatmake.

On both it builds without warnings and the demo was exercised inside tmux, with simulated
keyboard and mouse (including wheel, scroll bar drag and terminal resize).  The programs
in `examples/` also build and pass the same kind of test on both.

## Distribution and license

See [docs/DISTRIBUTION.md](docs/DISTRIBUTION.md) to ship programs built with the library.
ada-tv is licensed under the [Apache License 2.0](LICENSE).
