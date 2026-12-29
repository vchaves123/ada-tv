# Distributing programs built with ada-tv

## Recommendation

Link the GNAT runtime statically and ship one file.

    gprbuild -p -P myapp.gpr -bargs -static -largs -s

`-s` strips symbols.  Check the result with `ldd bin/hello`: `libgnat` must not appear.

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

| Way | Ship | Bytes | Needs on the target | Linker options |
|---|---|---|---|---|
| **Static GNAT runtime** | program | 802,664 | glibc 2.34 or newer | `-bargs -static` |
| Fully static | program | 1,731,880 | a Linux x86_64 kernel | `-bargs -static -largs -static` |
| Bundled runtime | program + `libgnat-11.so` | 370,272 + 4,411,768 | glibc 2.34 or newer | `-bargs -shared -largs '-Wl,-rpath,$ORIGIN'` |
| System runtime | program | 370,272 | the `libgnat` package (EPEL) | `-bargs -shared` |

- **Bundled runtime:** copy `libgnat-11.so` (from `/usr/lib64`) into the program's
  folder; the `$ORIGIN` path makes the program find it there.
- **Fully static:** it embeds glibc, which is under the LGPL.  Distributing such a
  program obliges you to let users relink it with another glibc.  Prefer the first row
  unless the target has a very old or unusual C library.

Tested on Oracle Linux 9.9 without GNAT installed: the static runtime, fully static and
bundled programs started and exited normally; the system runtime one failed to start
because `libgnat` was missing, as expected.  Other distributions were not tested.

## NetBSD

The `gcc14-gnat` package links the GNAT runtime statically by default: the program only
needs `libc`.  Build with `gnatmake` (see the quick start) and add `-largs -s` to strip.
The demo, built with `-Os -gnatp`, has 761,768 bytes.  It was not run on a NetBSD machine
without GNAT.

A program built on one system does not run on the other: build on each.

## What to check before shipping

- The program needs a UTF-8 terminal with mouse reports in SGR format.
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
