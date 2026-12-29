# Text mode object library (Ada)

Written from scratch, following the public Turbo Vision model.

## Build and run

    gprbuild -p -P tv.gpr
    ./bin/text/demo

Requires GNAT, gprbuild and a UTF-8 terminal with mouse support (SGR format).

## Keys

F2 new machine, F3 tree, F10 menu, F6 next window, Tab/Shift-Tab change field,
Alt+letter triggers a shortcut, Enter/Esc confirm or cancel the dialog, Alt-X exits.

Tab moves between controls; inside check boxes and radio buttons the arrows move and
Space marks.  The focused item or button is highlighted.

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

Separate TScrollBar and TScroller, editor/memo, THistory, nested submenus,
window resizing, right mouse button, combo box, graphical backend.

## Tested

Linux (AlmaLinux 9.9, x86_64, GNAT 11.5): builds without warnings; the demo was
exercised inside tmux, with simulated keyboard and mouse (including wheel and scroll bar
drag).  Not tested on NetBSD.
