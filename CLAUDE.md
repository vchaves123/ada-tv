# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

A text mode UI library in Ada, written from scratch on the Turbo Vision model.
Everything in the repository is in English: code, comments, on-screen text and docs.
Names follow the original Turbo Vision API; where there is no original equivalent, use a
descriptive English name.

`CONTEXT.md` keeps the goal, decisions and next step between sessions; read it before
proposing features and update it when the state changes. `README.md` lists the keys, where
each Turbo Vision object lives and what is still missing.

## Build and run

    gprbuild -p -P tv.gpr                      # builds everything (text mode)
    ./bin/text/demo
    gprbuild -p -P tv.gpr -c -u views.adb      # compiles a single unit

- Requires GNAT, gprbuild and a POSIX system (`terminal.c` uses termios, poll and ioctl):
  it does not build natively on Windows. The terminal must be UTF-8 with SGR mouse.
- There are no automated tests or linter. Verification is building without warnings
  (`-gnatwa`) and exercising `demo` in a terminal (tmux works).
- `tv.gpr` uses `-gnat2012` (no Ada 2022), `-gnatW8` (UTF-8 sources) and `-gnata`.

## Architecture

Layers, bottom up:

- `src/drivers.ads` is the contract with the backend (cells, colors, events). The body
  lives in `src/backend/$MODE/`; only `text` exists today (`drivers.adb` + `terminal.c`).
  The planned graphical mode is another body of the same `Drivers`, so nothing above it
  may depend on a terminal.
- `Views`: `TView`, `TGroup`, `TWindow`, clipped drawing (`TPainter`) and event routing.
- `Dialogs` (`TDialog` and its controls), `Outline` (`TOutline`, a tree of `TNode`) and
  `Menus`.
- `App`: `TDeskTop` and `TApplication`, the main loop (redraw everything, read one event,
  dispatch) and modal dialogs.

`demo/demo.adb` is the usage example and the project's main program.

### Events

- `HandleEvent` consumes an event by setting `E.What` to `evNothing`, or turns it into an
  `evCommand`, which goes up to `App`. `Command = 0` is ignored; `TCluster` uses it so its
  `TGroup` gives it focus after an Alt+letter.
- Application commands start at `cmUser` (100). `cmQuit` and `cmClose` are handled by
  `Run`; the others reach its `OnCommand` callback.
- Coordinates are relative to the owner: `TGroup` and `TApplication` translate the mouse on
  the way down. Keys go to the focused child first; what is left becomes Tab or is offered
  to the siblings (Alt).
- `evMouseWheel` goes to the view under the pointer without moving the focus. Scrolling
  lists share `DrawScrollBar`, `ScrollBarTarget` and `WheelScroll` from `Views`.
- Outside modal dialogs, the order is menu bar, status line, desktop.
- With a modal dialog, menu and status get nothing, and `ExecView` only returns with
  `cmOK`, `cmCancel` or `cmClose`; any other command is dropped.

### Memory ownership

- `Insert` transfers ownership of the child to the group; `Delete` removes without
  destroying.
- `ExecView` removes the dialog when it returns but does not destroy it: read the fields,
  then call `Dispose`. Pointers to its children are invalid from then on.
- `AddRoot` and `AddChild` transfer ownership of the node; `TOutline.Done` frees the whole
  tree with the dialog.
- The last of `Children` is on top. Do not reorder the list while traversing it (see
  `TDeskTop.HandleEvent`).

### Text

Everything that goes to the screen is `Wide_Wide_String`. `~X~` marks the shortcut letter
(`"E~x~it"`); use `CStrLen` instead of `'Length` to compute widths.
