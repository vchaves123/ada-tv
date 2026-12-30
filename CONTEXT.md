# Project context (to continue in another session)

## Goal
An Ada library modeled on Turbo Vision, text mode only.

## Decisions
- Everything in the project is in English: code, on-screen text and documentation.
- Names follow the original Turbo Vision API (`TView`, `HandleEvent`, `cmQuit`...).
- No graphical mode (decided 2026-12-30): the installer it is meant for runs on VGA text
  and serial consoles.
- Later: a minimal NetBSD installer (detects EFI or BIOS) and a first-boot
  configurator.  The installer comes later, in parts.

## State
- Text mode, translated to English with the original API names, builds without warnings
  and the demo works on Linux (AlmaLinux 9.9, GNAT 11.5) and NetBSD 11.1 (GNAT 14.3),
  tested in tmux.
- The back-end is curses (2026-12-30); the old one with its own terminal code was removed.
  On the NetBSD VGA console the author tested mouse, Shift+Tab, close box and scroll
  arrows by hand.  Not tested: a serial line.  The console workarounds are in
  `src/backend/curses/screen.c`.
- NetBSD boots `ada-tv-netbsd` with `xdm`, which holds the mouse: stop it
  (`/etc/rc.d/xdm stop`) to test the console mouse.  Leave the test VMs running.
- Added: multiple selection in `TListBox`, `TOutline`/`TNode` (tree), mouse wheel, scroll
  bar drag and a visible focus on buttons, check boxes, radio buttons and lists.
- NetBSD test VM: `ada-tv-netbsd` in OLVM (from `netbsd11-template`).  `gcc14-gnat` comes
  from pkgsrc; there is no gprbuild package, so the build uses `gnatmake` (see README).
- Linux test VM: `ada-tv-test` in OLVM.  EL9 has `gcc-gnat` only in EPEL, older than the current
  `gcc`; the VM's GCC was downgraded to 11.5.0-5 (from the 9.5 vault) to install it.

- Menus have separators (`NewSeparator`) and nested submenus (`BeginSubMenu`,
  `EndSubMenu`).  `TMenuBar.Cursors` holds one cursor per open level.
- The NetBSD `tmux` 3.6b server sometimes exits in the middle of a test script (no core,
  cause not found); running it again passes.
- Documentation: quick start, shipping guide, `examples/` and an HTML API reference made
  by `tools/docgen.adb`.  License: Apache 2.0, copyright vchaves123.
- `ada-tv-test` has `libgnat-static` and `glibc-static`, so GNAT links the runtime
  statically there by default.

## Background work (branch `feature/gui`)
- The graphical mode once planned on this branch was dropped.  `../ada-slim-fltk`, the
  generic FLTK library started for it, goes on as a separate project.
- Follow Turbo Vision wherever it solves the problem.  The interface must never freeze:
  it runs in its own task (`docs/design/background-work.md`).  In text
  mode programs use `Lock`/`Unlock` to change visible views; this was chosen while the
  author was away and is **to be reviewed**.
- `docs/ROADMAP.md` lists what is missing compared with Turbo Vision, in order.

- Text cursor: a static underline drawn by the library (a block and blinking were tried
  and rejected).  On the NetBSD console the hidden cursor leaves one dark cell, parked in
  the bottom right corner and accepted by the author (checked on the VGA, demo build 8).

## Next step
Uncommitted on `main`: the text cursor, window flags, resize and zoom (F5, F8), and
`Progress_Bars` and
`Msg_Box`, all shown by demo build 12 (F4 runs a job, File > Rename asks and confirms).  Object fields are private and
calls use `Object.Method`.  Pending: the author's check of
build 12 on the NetBSD VGA and serial line.  Offered, not decided: draw lines with
the terminal's graphic characters when there is no UTF-8.
Open, left for later: on the NetBSD VGA console some window frame cells show a black
background after a job or a move, now and then.  Sending the same bytes again drew them
correctly.
