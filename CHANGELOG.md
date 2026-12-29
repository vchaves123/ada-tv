# Changelog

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
