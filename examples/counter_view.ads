--  A control of our own: a number changed with + and -, or with a click.
with Drivers; use Drivers;
with Views;   use Views;

package Counter_View is

   type TCounter is new TView with private;
   type PCounter is access all TCounter'Class;

   --  Draws the number, highlighted while the control has the focus.
   overriding procedure Draw (C : in out TCounter; P : TPainter);

   --  + and - change the number; a click adds one.
   overriding procedure HandleEvent (C : in out TCounter; E : in out TEvent);

   --  Takes the focus with Tab and clicks.
   overriding function Selectable (C : TCounter) return Boolean;

   --  Creates the control at X, Y of its owner.
   function NewCounter (X, Y : Integer) return PCounter;

   --  The number shown.
   function Value (C : TCounter'Class) return Integer;

   --  Changes the number.  Any task may call it: it locks by itself.
   procedure SetValue (C : in out TCounter'Class; Value : Integer);

private

   type TCounter is new TView with record
      Count : Integer := 0;
   end record;

end Counter_View;
