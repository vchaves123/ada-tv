--  TMenuPopup: a menu that opens anywhere, such as the context menu of a right
--  click.
--
--  The application receives cmContext when the right button is pressed (see
--  App.ContextX); answer it with App.Popup.
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Views;   use Views;

package Popups is

   --  A box of entries.  Up, Down, Enter, the marked letter or a click choose;
   --  Esc or a click outside close it.
   type TMenuPopup is new TDialog with private;

   --  Reference to a popup menu.
   type PMenuPopup is access all TMenuPopup'Class;

   --  Creates an empty menu.
   function NewMenuPopup return PMenuPopup;

   --  Appends an entry; the menu grows to fit.
   procedure NewItem (M : in out TMenuPopup'Class; Name : Wide_Wide_String;
                      Command : Natural);

   --  Command of the entry chosen, or 0.
   function Chosen (M : TMenuPopup'Class) return Natural;

   --  Draws the box and the entries.
   overriding procedure Draw (D : in out TMenuPopup; P : TPainter);

   --  Moves and chooses.
   overriding procedure HandleEvent (D : in out TMenuPopup; E : in out TEvent);

   --  Always True.
   overriding function ClosesOutside (D : TMenuPopup) return Boolean;

private

   type TEntry is record
      Name    : Unbounded_Wide_Wide_String;
      Command : Natural;
   end record;

   package Entry_Vectors is new Ada.Containers.Vectors (Positive, TEntry);

   type TMenuPopup is new TDialog with record
      Entries : Entry_Vectors.Vector;
      Here    : Positive := 1;       --  entry under the cursor
      Choice  : Natural := 0;        --  command chosen
   end record;

end Popups;
