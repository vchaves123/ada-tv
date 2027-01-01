with Locking;

package body Counter_View is

   overriding procedure Draw (C : in out TCounter; P : TPainter) is
      Back : constant TColor := (if P.Focused then Green else Cyan);
   begin
      FillRect (P, 0, 0, C.Width, 1, ' ', Black, Back);
      WriteStr (P, 1, 0, Integer'Wide_Wide_Image (C.Count), Black, Back);
   end Draw;

   overriding procedure HandleEvent (C : in out TCounter; E : in out TEvent) is
   begin
      if E.What = evMouseDown then
         C.Count := C.Count + 1;
      elsif E.What = evKeyDown and then E.KeyCode = kbChar
        and then E.CharCode in '+' | '-'
      then
         C.Count := C.Count + (if E.CharCode = '+' then 1 else -1);
      else
         return;                 --  not ours: leave it for the others
      end if;
      E.What := evNothing;       --  used
   end HandleEvent;

   overriding function Selectable (C : TCounter) return Boolean is (True);

   function NewCounter (X, Y : Integer) return PCounter is
      C : constant PCounter := new TCounter;
   begin
      C.SetBounds (X, Y, 10, 1);
      return C;
   end NewCounter;

   function Value (C : TCounter'Class) return Integer is (C.Count);

   procedure SetValue (C : in out TCounter'Class; Value : Integer) is
      Hold : Locking.Guard (Changes => True);   --  until the end of this scope
   begin
      C.Count := Value;
   end SetValue;

end Counter_View;
