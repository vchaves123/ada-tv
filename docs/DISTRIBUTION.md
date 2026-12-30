# Distributing programs built with ada-tv

## Recommendation

Link the GNAT runtime statically and ship one file.

    gprbuild -p -P myapp.gpr -bargs -static -largs -s

`-s` strips symbols.  Check the result with `ldd bin/hello`: `libgnat` must not appear.
The curses libraries stay dynamic and must be on the target (see below).

## Linux

On AlmaLinux, RHEL and relatives the static runtime is a separate package.  On the
**build** machine only:

    dnf install libgnat-static          # EPEL
    dnf install glibc-static            # CRB, only for a fully static program

Without `libgnat-static`, GNAT links `libgnat` dynamically without saying so.  With it
installed, static linking becomes the default.  State what you want (`-bargs -static` or
`-bargs -shared`) and check with `ldd`.

### Choices

Sizes are those of the demo, built on AlmaLinux 9.9 (GNAT 11.5) with
`-cargs -Os -g0 -cargs:Ada -gnatp -largs -s`.  `-gnatp` removes Ada's runtime checks;
leave it out if you prefer errors to be caught.

Every way also needs, on the target, `libncursesw.so.6` and `libtinfo.so.6` and the
terminal database (on AlmaLinux: `ncurses-libs` and `ncurses-base`, part of a normal
installation).

| Way | Ship | Bytes | Needs on the target | Linker options |
|---|---|---|---|---|
| **Static GNAT runtime** | program | 935,248 | glibc 2.34 or newer, curses | `-bargs -static` |
| Bundled runtime | program + `libgnat-11.so` + `libgnarl-11.so` | 452,824 + 4,411,768 + 278,928 | glibc 2.34 or newer, curses | `-bargs -shared -largs '-Wl,-rpath,$ORIGIN'` |
| System runtime | program | 452,824 | the `libgnat` package (EPEL), curses | `-bargs -shared` |

- **Bundled runtime:** copy `libgnat-11.so` and `libgnarl-11.so`, the tasking part (from
  `/usr/lib64`), into the program's folder; the `$ORIGIN` path makes the program find them
  there.
- **Fully static** programs also need `ncurses-static` on the build machine and were not
  built with the curses back-end.  They embed glibc, which is under the LGPL: whoever
  distributes one must let users relink it with another glibc.

The bundled program was run on the build machine only.  None of these was tried yet on a
machine without GNAT.

## NetBSD

The `gcc14-gnat` package links the GNAT runtime statically by default: the program only
needs libraries of the base system (`libcurses`, `libterminfo`, `libpthread` and `libc`).
Build with `gnatmake` (see the quick start) and add `-largs -s` to strip.  The demo, built
with `-Os -gnatp`, has 919,784 bytes.  It was not run on a NetBSD machine without GNAT.

A program built on one system does not run on the other: build on each.

## What to check before shipping

- The program needs a terminal with a terminfo entry (UTF-8 for line drawing and accents,
  mouse reports in SGR format) or the NetBSD console.
- `ldd` shows only what the target has.
- `LICENSE` and `NOTICE` of ada-tv go with your program.

## Licenses

This is a summary, not legal advice.

- **ada-tv** is under the [Apache License 2.0](../LICENSE).  You may use it in closed
  products; ship its `LICENSE` and `NOTICE`.
- **GNAT runtime** (`libgnat`) is under GPL 3 with the GCC Runtime Library Exception: it
  does not put your program under the GPL, linked statically or not.  If you distribute
  the `libgnat-11.so` file itself, you distribute a GPL library and must offer its source
  code.
- **glibc** is under the LGPL; it matters only if you link it statically.
