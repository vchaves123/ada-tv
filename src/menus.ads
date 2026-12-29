--  TMenuBar and TStatusLine.
--
--  TApplication already has one of each; a program only adds entries to them.
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Drivers; use Drivers;
with Views;   use Views;

package Menus is

   --  An entry of a menu.
   type TMenuItem is record
      Name    : Unbounded_Wide_Wide_String;  --  label, with an optional ~ mark
      Command : Natural;                     --  command sent when chosen
   end record;

   --  List of menu entries.
   package MenuItemVectors is new Ada.Containers.Vectors (Positive, TMenuItem);

   --  A menu of the bar and its entries.
   type TSubMenu is record
      Name  : Unbounded_Wide_Wide_String;  --  title on the bar
      Items : MenuItemVectors.Vector;      --  entries
   end record;

   --  List of menus.
   package SubMenuVectors is new Ada.Containers.Vectors (Positive, TSubMenu);

   --  The bar at the top of the screen.  F10 or a click opens a menu and
   --  Alt+letter opens the one with that letter.
   type TMenuBar is new TView with record
      SubMenus : SubMenuVectors.Vector;  --  menus, from left to right
      Opened   : Natural := 0;     --  open menu, 0 = closed
      Item     : Positive := 1;    --  entry under the cursor
   end record;

   --  Draws the bar and the open menu.
   overriding procedure Draw (M : in out TMenuBar; P : TPainter);

   --  Opens, navigates and closes menus; turns a choice into an evCommand.
   overriding procedure HandleEvent (M : in out TMenuBar; E : in out TEvent);

   --  Appends a menu to the bar.
   procedure NewSubMenu (M : in out TMenuBar; Name : Wide_Wide_String);

   --  Appends an entry to the last menu created.  Call NewSubMenu first.
   procedure NewItem (M : in out TMenuBar; Name : Wide_Wide_String;
                      Command : Natural);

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

   --  The line at the bottom of the screen, with global shortcuts.
   type TStatusLine is new TView with record
      Items : StatusItemVectors.Vector;  --  entries, from left to right
   end record;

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

end Menus;
