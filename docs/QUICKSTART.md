# ada-tv quick start

ada-tv is a text mode UI library in Ada on the Turbo Vision model.  This page takes you
from nothing to a running program and then shows each widget.  Every declaration is
described in the [API reference](api/index.html).

## 1. What you need

- Linux or NetBSD with GNAT.  gprbuild is used below; on NetBSD, which has no gprbuild
  package, see [Without gprbuild](#without-gprbuild).
- The ncurses development files on Linux (`ncurses-devel` on AlmaLinux); NetBSD has
  curses in the base system.
- A UTF-8 terminal with mouse support in SGR format, or the NetBSD console.

## 2. Your first program

Make a folder for your program and put the library inside it:

    mkdir myapp
    cd myapp
    git clone https://github.com/vchaves123/ada-tv.git

Create `myapp.gpr`:

```ada
project Myapp is
   for Languages use ("Ada", "C");
   for Source_Dirs use (".", "ada-tv/src", "ada-tv/src/backend/curses");
   for Object_Dir use "obj";
   for Exec_Dir use "bin";
   for Main use ("hello.adb");
   for Create_Missing_Dirs use "True";

   package Compiler is
      --  -gnatW8 is required: the sources are UTF-8
      for Default_Switches ("Ada") use ("-gnat2012", "-gnatW8", "-gnatwa");
   end Compiler;

   package Linker is
      for Default_Switches ("Ada") use ("-lncursesw", "-ltinfo");
   end Linker;
end Myapp;
```

Create `hello.adb`:

```ada
with App;     use App;
with Dialogs; use Dialogs;
with Views;   use Views;

procedure Hello is
   Application : TApplication;
   Window      : constant PWindow := NewWindow (20, 5, 40, 7, "Hello");

   --  no commands of our own yet
   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is null;
begin
   Window.Insert (NewStaticText (13, 3, "Hello, world!"));
   Application.Insert (Window);

   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Hello;
```

Build and run:

    gprbuild -p -P myapp.gpr
    ./bin/hello

```
╔═[■]═══════════ Hello ════════════════╗
║                                      ║
║                                      ║
║            Hello, world!             ║
║                                      ║
║                                      ║
╚══════════════════════════════════════╝
```

Alt-X exits.  If you do not give the program a way to send `cmQuit` (a status line key,
a menu entry or a button), the user cannot leave it.

## 3. Five ideas to know

1. **The application.**  Declare one `TApplication`, fill its `MenuBar` and `StatusLine`,
   and call `Run`.  `Run` returns after `cmQuit`.
2. **Commands.**  Buttons, menus and status keys send numbers.  Yours start at `cmUser`;
   they arrive at the procedure you pass to `Run`.
3. **Ownership.**  What you `Insert` belongs to the group that receives it.  Do not free
   it yourself.
4. **Dialogs.**  `ExecView` runs a dialog and returns `cmOK`, `cmCancel`, `cmClose`, `cmYes` or
    `cmNo`; `MessageBox` and `InputBox` (package `Msg_Box`) are ready-made dialogs.
   Read the controls, **then** call `Dispose`.  Any other command is ignored while a
   dialog is open.
5. **Coordinates** are cells, starting at 0, relative to the owner.  In a label, `~X~`
   marks the shortcut letter: `"E~x~it"`.

The dialog pattern, used by most examples below:

```ada
declare
   D    : PDialog := NewDialog (18, 5, 44, 10, "Input");
   Name : constant PInputLine := NewInputLine (10, 2, 28);
begin
   D.Insert (Name);
   D.Insert (NewButton (10, 6, "~O~K", cmOK, IsDefault => True));
   D.Insert (NewButton (24, 6, "~C~ancel", cmCancel));

   if Application.ExecView (D) = cmOK then
      null;   --  use Name.GetData here
   end if;
   Dispose (D);
end;
```

Tab and Shift-Tab move between controls, Enter presses the default button and Esc
cancels.

## 4. The widgets

Each one has a complete program in [`examples/`](../examples).  Build them all from the
library folder:

    gprbuild -p -P examples/examples.gpr
    ./bin/examples/list_box

In the examples that open a dialog, press F2.  Without gprbuild, build one example at a
time with the commands of [Without gprbuild](#without-gprbuild), using `src` and
`src/backend/curses` in place of the `ada-tv/...` paths and `examples/list_box.adb` as the
program.

### Button: `TButton`

[examples/buttons.adb](../examples/buttons.adb)

```ada
Window.Insert (NewButton (6, 3, "~H~ello", cmHello));
Window.Insert (NewButton (22, 3, "E~x~it", cmQuit));
```

```
╔═[■]══════════ Buttons ═══════════════╗
║                                      ║
║                                      ║
║     ► Hello ◄▄        Exit   ▄       ║
║      ▀▀▀▀▀▀▀▀▀       ▀▀▀▀▀▀▀▀▀       ║
║                                      ║
║                                      ║
╚══════════════════════════════════════╝
```

Press it with a click, with Enter or Space when it has the focus (`►◄`), or with Alt and
the marked letter.

### Input line: `TInputLine`

[examples/input_line.adb](../examples/input_line.adb)

```ada
Name : constant PInputLine := NewInputLine (10, 2, 28, MaxLen => 40);
...
Name.SetData ("world");        --  initial contents
...
Name.GetData                  --  what the user typed
```

```
║  Name:  world                            ║
```

`Password => True` shows `*` instead of the characters.

### Check boxes: `TCheckBoxes`

[examples/check_boxes.adb](../examples/check_boxes.adb)

```ada
Labels.Append ("~S~SH");
Labels.Append ("~N~TP");
...
Boxes : constant PCheckBoxes := NewCheckBoxes (3, 2, 30, Labels);
...
if Boxes.Mark (1) then              --  is the first box checked?
```

```
║   [X] SSH                            ║
║   [ ] NTP                            ║
```

Arrows move, Space checks.  Up to 30 items.

### Radio buttons: `TRadioButtons`

[examples/radio_buttons.adb](../examples/radio_buttons.adb)

```ada
Radios : constant PRadioButtons := NewRadioButtons (3, 2, 30, Labels);
...
Radios.Selected               --  index of the chosen item, from 1
```

```
║   (•) DHCP                           ║
║   ( ) Static                         ║
```

The first item starts chosen.

### List box: `TListBox`

[examples/list_box.adb](../examples/list_box.adb)

```ada
One  : constant PListBox := NewListBox (3, 3, 24, 4, Items);
Many : constant PListBox := NewListBox (32, 3, 24, 4, Items, Multiple => True);
...
Items.Element (One.FocusedItem)    --  the chosen item
Many.IsSelected (I)                 --  is item I marked?
```

```
║  One                          Many (Space marks)         ║
║   NetBSD                ▲      [X] NetBSD            ▲   ║
║   FreeBSD               ■      [ ] FreeBSD           ■   ║
║   OpenBSD               ░      [X] OpenBSD           ░   ║
║   Linux                 ▼      [ ] Linux             ▼   ║
```

Arrows, PgUp, PgDn, Home, End, the mouse wheel and the scroll bar move.  `SetSelected`
marks an item from the program.

### Tree: `TOutline` and `TNode`

[examples/tree.adb](../examples/tree.adb)

```ada
View : constant POutline := NewOutline (3, 2, 44, 8);
Root : constant PNode := NewNode ("Fruits", Expanded => True);
Red  : constant PNode := NewNode ("Red");
...
AddChild (Red, NewNode ("Apple"));
AddChild (Root, Red);
View.AddRoot (Root);
...
GetText (View.FocusedNode)    --  read it before Dispose
```

```
║   - Fruits                                  ▲  ║
║   ├─- Red                                   ░  ║
║   │ ├── Apple                               ■  ║
║   │ └── Cherry                              ░  ║
║   └── Banana                                ░  ║
```

Right or `+` opens a node, Left or `-` closes it.  Enter on a leaf presses OK.

### Menu bar and status line: `TMenuBar`, `TStatusLine`

[examples/menu.adb](../examples/menu.adb)

```ada
Application.MenuBar.NewSubMenu ("~F~ile");
Application.MenuBar.NewItem ("~N~ew          F2", cmNew);
Application.MenuBar.BeginSubMenu ("~R~ecent");
Application.MenuBar.NewItem ("~N~otes.txt", cmNotes);
Application.MenuBar.NewItem ("~T~asks.txt", cmTasks);
Application.MenuBar.EndSubMenu;
Application.MenuBar.NewSeparator;
Application.MenuBar.NewItem ("E~x~it      Alt-X", cmQuit);

Application.StatusLine.NewStatusKey ("~F2~ New", cmNew, KeyCode => kbF2);
```

```
  File  Help
 ┌───────────────────┐
 │ New          F2   │┌───────────┐
 │ Recent          ► ││ Notes.txt │
 ├───────────────────┤│ Tasks.txt │
 │ Exit      Alt-X   │└───────────┘
 └───────────────────┘
```

`NewSeparator` draws a line that the cursor skips.  Entries added between `BeginSubMenu`
and `EndSubMenu` go into a submenu, and submenus can be nested.  Enter or Right opens one,
Left or Esc goes back a level, F10 closes the menu and a `~` letter picks an entry.  A
submenu opens to the left when there is no room on the right.

The text `F2` in a menu entry is only a label: the status line is what makes the key
work.  `kbF2` is declared in `Drivers`.

### Terminal and background work: `TTerminal`

[examples/tail.adb](../examples/tail.adb) follows a file: `./bin/examples/tail FILE`.

## Forms, editing and help

[examples/form.adb](../examples/form.adb) shows labels, validators (a range and a picture) and
the history of a field.  [examples/editor.adb](../examples/editor.adb) is a small editor with
edit windows, the file dialog, a popup menu on the right button and F1 help.

```ada
Log : constant PTerminal := NewTerminal (1, 1, 72, 18);
--  from any task
Log.WriteLine ("ready");
```

`OnCommand` may take as long as it needs: the screen keeps working.  A view that is already
on screen is changed through procedures, which lock by themselves:

```ada
Window.SetTitle ("Done");
List.AddItem ("another line");
```

To make several changes appear at once, put them between `Application.Lock` and
`Application.Unlock`.  A task sends a command to `Run` with `PostCommand`.  A task that
changes views must end before they are disposed of; only `TTerminal` may be written to
after that.

## Without gprbuild

With `gnatmake` (NetBSD: `pkgin install gcc14-gnat`, then add
`/usr/pkg/gcc14-gnat/bin` to `PATH`), from your program's folder:

    mkdir -p obj bin
    gcc -c ada-tv/src/backend/curses/screen.c -o obj/screen.o
    gnatmake -gnat2012 -gnatW8 -D obj -aIada-tv/src -aIada-tv/src/backend/curses \
        hello.adb -o bin/hello -largs $PWD/obj/screen.o -lcurses -lterminfo

On Linux, link with `-lncursesw -ltinfo` in place of `-lcurses -lterminfo`.
