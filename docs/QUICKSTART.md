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

### Labels and text: `TStaticText`, `TLabel`, `TParamText`

[examples/lists.adb](../examples/lists.adb)

```ada
D.Insert (NewLabel (3, 2, "~T~ype to search", List));   --  Alt-T focuses the list
Total : constant PParamText := NewParamText (3, 9, 50, "{1} fruits, {2} toppings.");
...
Total.SetParam (1, "4");       --  fills {1}; {1} to {9} are allowed
```

`NewStaticText` is a fixed text; `SetText` changes it.

### Sorted list: `TSortedListBox`

[examples/lists.adb](../examples/lists.adb)

```ada
List : constant PSortedListBox := NewSortedListBox (3, 3, 22, 5, Fruits);
```

The items are shown in order, and typing the first letters moves to the item.

### Check boxes with several states: `TMultiCheckBoxes`

[examples/lists.adb](../examples/lists.adb)

```ada
--  one character for each state
Boxes : constant PMultiCheckBoxes := NewMultiCheckBoxes (30, 3, 22, Toppings, " X?");
...
Boxes.State (1)                --  0, 1 or 2
```

### Validators and history: `TValidator`, `THistory`

[examples/form.adb](../examples/form.adb)

```ada
Port.SetValidator (NewRangeValidator (1, 65535));
Date.SetValidator (NewPXPictureValidator ("##/##/####"));
D.Insert (NewHistory (45, 2, Name, Id => 1));     --  button with earlier values of Name
```

A dialog does not close with OK while a field is not valid.  There are also
`NewFilterValidator` (allowed characters) and `NewStringLookupValidator` (allowed words).

### Scrolling text: `TScroller`, `TScrollBar`

[examples/scroller.adb](../examples/scroller.adb)

```ada
Text : constant PScroller := NewScroller (1, 1, 57, 13);
Down : constant PScrollBar := NewScrollBar (58, 1, 13);
Side : constant PScrollBar := NewScrollBar (1, 14, 57, Vertical => False);
...
Window.Insert (Text);          --  then the bars
Window.Insert (Down);
Window.Insert (Side);
Text.SetScrollBars (Side, Down);
Text.AddLine ("...");
```

### Several lines of text: `TMemo`

[examples/memo.adb](../examples/memo.adb)

```ada
Field : constant PMemo := NewMemo (3, 3, 49, 8);
...
Field.SetText (Old);
...
Field.GetText                  --  lines separated by line feeds
```

`Field.SetScrollBar (Bar)` links a scroll bar.

### Editor: `TFileEditor`, `TEditWindow`

[examples/editor.adb](../examples/editor.adb)

```ada
Application.Insert (NewEditWindow (2, 1, 74, 20, "notes.txt"));
```

Ctrl+S saves, Ctrl+Z undoes, Ctrl+B starts and ends a selection, Ctrl+C copies, Ctrl+X
cuts and Ctrl+V pastes.

### Message boxes: `MessageBox`, `InputBox`

[examples/message_box.adb](../examples/message_box.adb)

```ada
if InputBox (Application, "Name", "Your name:", Name) = cmOK then
   Answer := MessageBox (Application, "Sure?", mfConfirmation or mfYesNoCancel);
end if;                        --  Answer is cmYes, cmNo or cmCancel
```

`Name` is an `Unbounded_Wide_Wide_String`.

### Files and directories: `TFileDialog`, `TChDirDialog`

[examples/files.adb](../examples/files.adb)

```ada
D := PDialog (NewFileDialog ("Open a file"));
if Application.ExecView (D) = cmOK then
   Tell (Application, PFileDialog (D).FileName);
end if;
Dispose (D);
```

`NewChDirDialog` works the same way; read `Directory`.

### Popup menu: `TMenuPopup`

[examples/editor.adb](../examples/editor.adb) opens one with the right button:

```ada
when cmContext =>
   Menu := NewMenuPopup;
   Menu.NewItem ("~O~pen...", cmOpen);
   Application.Popup (Menu, Application.ContextX, Application.ContextY);
```

`Popup` destroys the menu.

### Help: `THelpWindow`

[examples/editor.adb](../examples/editor.adb)

```ada
Help.Register (1, "Editor", "Ctrl+S saves.");
Application.StatusLine.NewStatusKey ("~F1~ Help", cmHelp, KeyCode => kbF1);
```

`SetHelpCtx (Topic)` on a view makes F1 open that topic while it has the focus.

### Colors: `TColorDialog` and themes

[examples/colors.adb](../examples/colors.adb)

```ada
D := PDialog (NewColorDialog);          --  the user chooses
SetPalette (MakePalette (thDark));      --  the program chooses
```

### Progress bar: `TProgressBar`

[examples/progress.adb](../examples/progress.adb), explained in [Tasks](#5-tasks).

```ada
Bar : constant PProgressBar := NewProgressBar (3, 2, 34, Total => 50);
...
Bar.SetProgress (I);           --  from any task
```

### Windows: tile, cascade, commands

[examples/windows.adb](../examples/windows.adb)

```ada
Application.MenuBar.NewItem ("~T~ile", cmTile);
Application.MenuBar.NewItem ("C~a~scade", cmCascade);
DisableCommand (cmNew);        --  menu and status line dim it
```

Alt+1 to Alt+9 go to a window, F5 zooms.  `SetFlags` chooses whether a window moves,
resizes, zooms or closes.

### Terminal: `TTerminal`

[examples/tail.adb](../examples/tail.adb) follows a file: `./bin/examples/tail FILE`.

```ada
Log : constant PTerminal := NewTerminal (1, 1, 72, 18);
...
Log.WriteLine ("ready");       --  from any task
```

### Screen areas and splash screen

[examples/splash.adb](../examples/splash.adb)

As in Turbo Vision, the menu bar and the status line are optional and the program chooses
the desktop area:

```ada
Application.ShowMenuBar (False);
Application.ShowStatusLine (False);
Application.SetDeskTopRows (0, 0);                         --  whole screen
Application.DeskTop.SetBackground (' ', LightGray, Blue);  --  plain color
...
Application.PostCommand (cmSplash);    --  delivered when Run starts
Application.Run (HandleCommand'Access);
```

The splash box stays until a key or a click.  How long it stays is up to your program, not
the library: the splash of the demo also closes after 5 seconds, with a task that posts
`cmOK` (`Splash` in [demo/gallery.adb](../demo/gallery.adb)).

## 5. Tasks

An Ada `task` is a piece of the program that runs at the same time as the rest.  You need
one only for work that must go on while the user keeps using the screen, such as filling a
progress bar.

### Who runs what

- `Run` draws the screen and reads keyboard and mouse in a task of its own.
- `OnCommand` runs in the task that called `Run`.  It may take long: the screen keeps
  working, but the next command waits until it returns.
- `ExecView` stops the handler until the dialog closes.  So a job that runs while its
  dialog is open needs **another task**.

### A job with a progress bar and Cancel

The complete program is [examples/progress.adb](../examples/progress.adb).  The heart of it:

```ada
declare
   task Worker;                          --  starts at the "begin" below

   task body Worker is
   begin
      for I in 1 .. Steps loop
         exit when Cancel.Requested;     --  the task stops by its own will
         delay 0.1;                      --  one step of your work
         Output.WriteLine ("Step" & Integer'Wide_Wide_Image (I));
         Bar.SetProgress (I);
      end loop;
      if not Cancel.Requested then
         Application.PostCommand (cmOK); --  closes the dialog
      end if;
   end Worker;
begin
   if Application.ExecView (D) /= cmOK then
      Cancel.Set;                        --  Cancel, Esc or the close box
   end if;
end;                                     --  waits here until Worker ends
Dispose (D);                             --  only now the bar may go
```

- **The task is declared in a block** around `ExecView`.  Ada does not leave the block
  while the task runs, so `Dispose` never takes the bar from under it.
- **Cancel is a request**, not a kill.  `Cancel` is a `protected` object, the Ada way for
  two tasks to share a value.  Check it between steps: a step that takes a minute makes
  Cancel take a minute.
- **`PostCommand`** is how a task talks to the program.  While a dialog is open, `cmOK`,
  `cmCancel`, `cmClose`, `cmYes` and `cmNo` close it; other commands wait for `OnCommand`.

### Changing the screen from a task

`SetProgress`, `WriteLine`, `SetText`, `SetData`, `AddItem` and the other procedures that
change views lock by themselves: call them from any task.  To make several changes appear
at once:

```ada
Application.Lock;
Status.SetText ("Done");
Window.SetTitle ("Finished");
Application.Unlock;
```

Do not wait for a task between `Lock` and `Unlock`: if it needs the lock, both wait
forever.  A task must end before the views it changes are disposed of; only `TTerminal`
may be written to after that.  More in [the design notes](design/background-work.md).

For small periodic work, such as a clock, override `Idle` instead of writing a task.

## 6. Write your own widget

A widget is a type derived from `TView` (or from `TDialog`, to run it with `ExecView`).
It overrides what it needs:

| Operation | What it does |
|-----------|--------------|
| `Draw (V, P)` | draws the widget; coordinates start at its own corner |
| `HandleEvent (V, E)` | reacts to keys and mouse |
| `Selectable (V)` | `True` if it can take the focus |
| `Done (V)` | releases what the widget allocated |

[examples/counter_view.ads](../examples/counter_view.ads) and
[its body](../examples/counter_view.adb) are a small control, used by
[examples/counter.adb](../examples/counter.adb).

```ada
overriding procedure Draw (C : in out TCounter; P : TPainter) is
   Back : constant TColor := (if P.Focused then Green else Cyan);
begin
   FillRect (P, 0, 0, C.Width, 1, ' ', Black, Back);
   WriteStr (P, 1, 0, Integer'Wide_Wide_Image (C.Count), Black, Back);
end Draw;
```

The rules:

1. **Put the type in a package specification**, not inside your main procedure: otherwise
   the overriding operations are not called and it cannot be inserted.
2. **Keep the fields private** and offer procedures and functions.
3. **A procedure that changes the widget locks**, so that any task may call it:

   ```ada
   procedure SetValue (C : in out TCounter'Class; Value : Integer) is
      Hold : Locking.Guard (Changes => True);   --  released at the end of the scope
   begin
      C.Count := Value;
   end SetValue;
   ```
4. **Mark the event as used** (`E.What := evNothing`) only if it was yours; what you leave
   goes to the others.  To send a command, set
   `E := (What => evCommand, Command => cmMine, others => <>)`.
5. **Draw only through the painter** (`FillRect`, `WriteStr`, `WriteCStr`); it clips to
   the widget's place on the screen.
6. **Create it with a function** that calls `SetBounds`, and give it to `Insert`, which
   becomes its owner.

A box that is shown on its own, such as the splash, derives from `TDialog`: see
[examples/splash_box.ads](../examples/splash_box.ads).

## 7. Build and test

```sh
gprbuild -p -P tv.gpr                      # library and demo
gprbuild -p -P examples/examples.gpr       # all the examples
```

The project has no automated tests.  A change is checked by building without warnings and
by using the programs.  `tmux` allows doing that from a script:

```sh
tmux new-session -d -s t -x 80 -y 25 ./bin/examples/progress
tmux send-keys -t t F2                     # press a key
sleep 1
tmux capture-pane -t t -p                  # print what is on the screen
tmux send-keys -t t Escape M-x             # M-x is Alt-X
```

`-e` in `capture-pane` keeps the colors.  The NetBSD console cannot be tested this way:
run the program on a real `wscons` screen.

## Without gprbuild

With `gnatmake` (NetBSD: `pkgin install gcc14-gnat`, then add
`/usr/pkg/gcc14-gnat/bin` to `PATH`), from your program's folder:

    mkdir -p obj bin
    gcc -c ada-tv/src/backend/curses/screen.c -o obj/screen.o
    gnatmake -gnat2012 -gnatW8 -D obj -aIada-tv/src -aIada-tv/src/backend/curses \
        hello.adb -o bin/hello -largs $PWD/obj/screen.o -lcurses -lterminfo

On Linux, link with `-lncursesw -ltinfo` in place of `-lcurses -lterminfo`.
