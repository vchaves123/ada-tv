# Changelog

## Unreleased

### Added

- `TLabel`, `TParamText`, `TSortedListBox`, `TMultiCheckBoxes` and `THistory`.
- Validators (package `Validators`), checked when a dialog is accepted; `TDialog.Valid`.
- `TScrollBar` and `TScroller`; `TEditor`, `TMemo`, `TFileEditor` and `TEditWindow`.
- `TFileDialog` and `TChDirDialog`; `TMenuPopup` and the right mouse button.
- F1 help (package `Help`); color themes and `TColorDialog`.
- `DisableCommand` and `EnableCommand`; numbered windows, `cmTile` and `cmCascade`.
- Ctrl and letter keys (`kbCtrl`).
- Menu bar and status line are optional (`ShowMenuBar`, `ShowStatusLine`), the desktop area
  can be changed (`SetDeskTopRows`) and so can its background (`SetBackground`).
- Commands posted before `Run` are kept; a splash screen in the demo.
- Examples for every widget, and how-tos on tasks, on writing a widget and on testing.
- Examples `form` and `editor`; a Widgets menu in the demo.
- The interface runs in its own task, so the screen never waits for the program:
  `Idle`, `PostCommand`, `Lock`/`Unlock` and `TTerminal`.
- Procedures that lock by themselves to change views on screen (`SetTitle`, `SetText`,
  `SetMark`, `NewList`, `AddItem`...).
- NetBSD VGA console: mouse through `/dev/wsmouse`, line drawing without UTF-8, Alt and
  Shift+Tab.
- `examples/tail.adb`.
- Windows can be resized and zoomed, with the mouse or with F5 (zoom) and F8 (move
  and size with the keyboard); `GrowMode` makes their contents follow.
- `SetFlags`: each window says whether it moves, grows, closes and zooms.
- `TProgressBar` (package `Progress_Bars`), updated from any task.
- Methods to read and change objects: `X`, `Y`, `Width`, `Height`, `GrowMode`,
  `SetBounds`, `MoveTo`, `ChildCount`, `Child`, `Current`, `SetCurrent`, `MakeFirst`,
  `HasFlag`, `Value`, `SetValue`, `IsExpanded` and `IsOpen`.
- `MessageBox` and `InputBox` (package `Msg_Box`), and the commands `cmYes` and
  `cmNo`.
- Demo: a job with a progress bar and a log window that stretches (F4), and a
  Window menu.
- Input lines show the text cursor as an underline drawn by the library, the same
  on any terminal; custom widgets can do the same with `PlaceCursor`.

### Changed

- **Incompatible:** the fields of the objects are private; use the methods.
  `Application.DeskTop`, `MenuBar` and `StatusLine` are now functions.
- Code and examples call methods as `Object.Method (...)` (Ada 2005 notation).
- The focused item of a list without the focus is marked by yellow text instead of a
  gray bar.

- Screen and terminal handling now use curses (ncursesw on Linux) in place of the
  library's own terminal code.  Programs build with `src/backend/curses` and link with
  curses.
- The `MODE` variable is gone; the demo is built in `bin/demo`.

## 0.1 (2026-12-29)

First release.  A text mode UI library in Ada on the Turbo Vision model, with the
original API names.

### Included

- Windows and modal dialogs on a desktop.
- Static text, buttons, input lines (with password mode), check boxes, radio buttons and
  list boxes with single or multiple selection.
- `TOutline`/`TNode`, a collapsible tree.
- Menu bar with separators and nested submenus, and a status line.
- Keyboard and mouse, including the wheel and scroll bar dragging.
- A demo and one example program per widget.
- Quick start, shipping guide and HTML API reference.

### Tested on

- AlmaLinux 9.9, x86_64, GNAT 11.5, gprbuild.
- NetBSD 11.1, amd64, GNAT 14.3, gnatmake.

Needs a POSIX system and a UTF-8 terminal with SGR mouse support.  It does not build
natively on Windows.

### Known limits

There is no editor/memo, separate scroll bar or scroller, history, combo box, window
resizing, right mouse button or graphical mode.  There are no automated tests.

Licensed under the Apache License 2.0.
