# Project context (to continue in another session)

## Goal
An Ada library modeled on Turbo Vision, with a text mode and, later, a graphical mode.

## Decisions
- Everything in the project is in English: code, on-screen text and documentation.
- Names follow the original Turbo Vision API (`TView`, `HandleEvent`, `cmQuit`...).
- Graphical mode: evaluate FLTK (test the FLTKAda binding first).
- Idea: a single executable that chooses graphical or text mode at run time.
- Later: a minimal NetBSD installer (detects EFI or BIOS) and a first-boot
  configurator.  The installer comes later, in parts.

## State
- Text mode, translated to English with the original API names, builds without warnings
  and the demo works on Linux (AlmaLinux 9.9, GNAT 11.5) and NetBSD 11.1 (GNAT 14.3),
  tested in tmux.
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

## Next step
Choose the next object (see "Not there yet" in the README).  Still untested: the demo on a
real NetBSD console (wscons), only through a terminal over SSH.
