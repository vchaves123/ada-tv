--  TMenuBar and TStatusLine.
--
--  TApplication already has one of each; a program only adds entries to them.
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Drivers; use Drivers;
with Views;   use Views;

package Menus is

   --  The bar at the top of the screen.  F10 or a click opens a menu and
   --  Alt+letter opens the one with that letter.  In an open menu, Enter or
   --  Right opens a submenu, and Left or Esc goes back one level.
   type TMenuBar is new TView with private;

   --  Reference to a menu bar.
   type PMenuBar is access all TMenuBar'Class;

   --  True while a menu is open.
   function IsOpen (M : TMenuBar'Class) return Boolean;

   --  Draws the bar and the open menu.
   overriding procedure Draw (M : in out TMenuBar; P : TPainter);

   --  Opens, navigates and closes menus; turns a choice into an evCommand.
   overriding procedure HandleEvent (M : in out TMenuBar; E : in out TEvent);

   --  Appends a menu to the bar.  This and the other operations that fill the
   --  menus and the status line lock by themselves.
   procedure NewSubMenu (M : in out TMenuBar; Name : Wide_Wide_String);

   --  Appends an entry to the menu being filled: the last one created by
   --  NewSubMenu or BeginSubMenu.  Call NewSubMenu first.
   procedure NewItem (M : in out TMenuBar; Name : Wide_Wide_String;
                      Command : Natural);

   --  Appends a horizontal line to the menu being filled.  The cursor skips it
   --  and it cannot be chosen.
   procedure NewSeparator (M : in out TMenuBar);

   --  Appends an entry that opens a submenu.  The entries added next go into it,
   --  until EndSubMenu.  Submenus can be nested.
   procedure BeginSubMenu (M : in out TMenuBar; Name : Wide_Wide_String);

   --  Ends the submenu being filled and goes back to the menu that holds it.
   procedure EndSubMenu (M : in out TMenuBar);

   --  The line at the bottom of the screen, with global shortcuts.
   type TStatusLine is new TView with private;

   --  Reference to a status line.
   type PStatusLine is access all TStatusLine'Class;

   --  Draws the entries.
   overriding procedure Draw (S : in out TStatusLine; P : TPainter);

   --  Turns a shortcut or a click on an entry into an evCommand.
   overriding procedure HandleEvent (S : in out TStatusLine; E : in out TEvent);

   --  Appends an entry.  Give KeyCode for a key such as kbF2, or Alt and
   --  CharCode for Alt+letter.  Command 0 makes an entry that only informs.
   procedure NewStatusKey (S : in out TStatusLine; Text : Wide_Wide_String;
                           Command : Natural; KeyCode : TKey := kbNoKey;
                           Alt : Boolean := False;
                           CharCode : Wide_Wide_Character := ' ');

private

   --  An entry of a menu.
   type TMenuItem is record
      Name    : Unbounded_Wide_Wide_String;  --  label; empty for a separator
      Command : Natural;                     --  command sent when chosen
      Child   : Natural := 0;                --  submenu in Nested, 0 = none
   end record;

   --  List of menu entries.
   package MenuItemVectors is new Ada.Containers.Vectors (Positive, TMenuItem);

   --  A menu and its entries.
   type TSubMenu is record
      Name  : Unbounded_Wide_Wide_String;  --  title
      Items : MenuItemVectors.Vector;      --  entries
   end record;

   --  List of menus.
   package SubMenuVectors is new Ada.Containers.Vectors (Positive, TSubMenu);

   --  List of positions, one for each open menu.
   package Index_Vectors is new Ada.Containers.Vectors (Positive, Positive);

   type TMenuBar is new TView with record
      SubMenus : SubMenuVectors.Vector;  --  menus of the bar, from left to right
      Nested   : SubMenuVectors.Vector;  --  submenus of all the menus
      Opened   : Natural := 0;     --  open menu, 0 = closed
      Cursors  : Index_Vectors.Vector;  --  entry under the cursor, per level
      Building : Index_Vectors.Vector;  --  submenus being filled
   end record;

   --  An entry of the status line.
   type TStatusItem is record
      Text     : Unbounded_Wide_Wide_String;  --  label, with an optional ~ mark
      Alt      : Boolean;                     --  the shortcut uses Alt
      KeyCode  : TKey;                        --  shortcut key without Alt
      CharCode : Wide_Wide_Character;         --  shortcut letter with Alt
      Command  : Natural;                     --  command sent
   end record;

   --  List of status line entries.
   package StatusItemVectors is new Ada.Containers.Vectors
     (Positive, TStatusItem);

   type TStatusLine is new TView with record
      Items : StatusItemVectors.Vector;  --  entries, from left to right
   end record;

end Menus;
