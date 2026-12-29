--  TMenuBar and TStatusLine.
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Drivers; use Drivers;
with Views;   use Views;

package Menus is

   type TMenuItem is record
      Name    : Unbounded_Wide_Wide_String;
      Command : Natural;
   end record;
   package MenuItemVectors is new Ada.Containers.Vectors (Positive, TMenuItem);

   type TSubMenu is record
      Name  : Unbounded_Wide_Wide_String;
      Items : MenuItemVectors.Vector;
   end record;
   package SubMenuVectors is new Ada.Containers.Vectors (Positive, TSubMenu);

   type TMenuBar is new TView with record
      SubMenus : SubMenuVectors.Vector;
      Opened   : Natural := 0;     --  0 = closed
      Item     : Positive := 1;
   end record;
   overriding procedure Draw (M : in out TMenuBar; P : TPainter);
   overriding procedure HandleEvent (M : in out TMenuBar; E : in out TEvent);
   procedure NewSubMenu (M : in out TMenuBar; Name : Wide_Wide_String);
   --  appends to the last submenu created
   procedure NewItem (M : in out TMenuBar; Name : Wide_Wide_String;
                      Command : Natural);

   type TStatusItem is record
      Text     : Unbounded_Wide_Wide_String;
      Alt      : Boolean;
      KeyCode  : TKey;
      CharCode : Wide_Wide_Character;
      Command  : Natural;
   end record;
   package StatusItemVectors is new Ada.Containers.Vectors
     (Positive, TStatusItem);

   type TStatusLine is new TView with record
      Items : StatusItemVectors.Vector;
   end record;
   overriding procedure Draw (S : in out TStatusLine; P : TPainter);
   overriding procedure HandleEvent (S : in out TStatusLine; E : in out TEvent);
   procedure NewStatusKey (S : in out TStatusLine; Text : Wide_Wide_String;
                           Command : Natural; KeyCode : TKey := kbNoKey;
                           Alt : Boolean := False;
                           CharCode : Wide_Wide_Character := ' ');

end Menus;
