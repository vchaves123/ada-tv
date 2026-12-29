# Text mode object library (Ada)

Written from scratch, following the public Turbo Vision model.

## Build and run

    gprbuild -p -P tv.gpr
    ./bin/text/demo

Requires GNAT, gprbuild and a UTF-8 terminal with mouse support (SGR format).

## Keys

F2 new machine, F10 menu, F6 next window, Tab/Shift-Tab change field,
Alt+letter triggers a shortcut, Enter/Esc confirm or cancel the dialog, Alt-X exits.

## Objects

| Turbo Vision             | Here                                   |
|--------------------------|----------------------------------------|
| TView, TGroup, TWindow   | Views                                  |
| TDialog                  | Dialogs                                |
| TStaticText, TButton     | Dialogs                                |
| TInputLine, TListBox     | Dialogs                                |
| TCheckBoxes              | Dialogs (up to 30 items)               |
| TRadioButtons            | Dialogs                                |
| TMenuBar, TStatusLine    | Menus                                  |
| TDeskTop, TApplication   | App                                    |

## Not there yet

Separate TScrollBar and TScroller, editor/memo, THistory, nested submenus,
window resizing, right button and mouse wheel, graphical backend.

## Tested

Linux (AlmaLinux 9.9, x86_64, GNAT 11.5): builds without warnings; the demo was
exercised inside tmux, with simulated keyboard and mouse.  Not tested on NetBSD.
