with Locking;

package body Scrollers is

   function Length (B : TScrollBar'Class) return Natural is
     (if B.Upright then B.Height else B.Width);

   procedure Set (B : in out TScrollBar'Class; Value : Integer) is
   begin
      B.Position := Integer'Max (B.Low, Integer'Min (B.High, Value));
   end Set;

   overriding procedure Draw (B : in out TScrollBar; P : TPainter) is
      N : constant Natural := Length (B);

      procedure Cell (I : Natural; Ch : Wide_Wide_String) is
      begin
         if B.Upright then
            WriteStr (P, 0, I, Ch, Blue, Cyan);
         else
            WriteStr (P, I, 0, Ch, Blue, Cyan);
         end if;
      end Cell;
   begin
      for I in 1 .. N - 2 loop
         Cell (I, "░");
      end loop;
      Cell (0, (if B.Upright then "▲" else "◄"));
      Cell (N - 1, (if B.Upright then "▼" else "►"));
      if B.High > B.Low and then N > 2 then
         Cell (1 + (B.Position - B.Low) * (N - 3) / (B.High - B.Low), "■");
      end if;
   end Draw;

   overriding procedure HandleEvent (B : in out TScrollBar; E : in out TEvent)
   is
      N : constant Natural := Length (B);
      I : constant Integer := (if B.Upright then E.Y else E.X);

      --  value for a click on cell I of the track
      procedure Jump is
      begin
         if N > 3 then
            Set (B, B.Low + (Integer'Max (1, Integer'Min (I, N - 2)) - 1)
                            * (B.High - B.Low) / (N - 3));
         end if;
      end Jump;
   begin
      if E.What = evMouseDown then
         if I <= 0 then
            Set (B, B.Position - 1);
         elsif I >= N - 1 then
            Set (B, B.Position + 1);
         else
            Jump;
            B.Dragging := True;
         end if;
      elsif E.What in evMouseMove | evMouseUp and then B.Dragging then
         Jump;
         B.Dragging := E.What /= evMouseUp;
      elsif E.What = evMouseWheel then
         Set (B, B.Position + 3 * E.Wheel);
      else
         return;
      end if;
      E.What := evNothing;
   end HandleEvent;

   function NewScrollBar (X, Y : Integer; Length : Positive;
                          Vertical : Boolean := True) return PScrollBar is
   begin
      return B : constant PScrollBar := new TScrollBar do
         B.Upright := Vertical;
         B.SetBounds (X, Y, (if Vertical then 1 else Length),
                      (if Vertical then Length else 1));
      end return;
   end NewScrollBar;

   procedure SetRange (B : in out TScrollBar'Class; Low, High : Integer) is
      Hold : Locking.Guard (Changes => True);
   begin
      B.Low := Low;
      B.High := Integer'Max (Low, High);
      Set (B, B.Position);
   end SetRange;

   procedure SetValue (B : in out TScrollBar'Class; Value : Integer) is
      Hold : Locking.Guard (Changes => True);
   begin
      Set (B, Value);
   end SetValue;

   function Value (B : TScrollBar'Class) return Integer is
      Hold : Locking.Guard (Changes => False);
   begin
      return B.Position;
   end Value;

   --  TScroller ------------------------------------------------------------

   function Last_Line (S : TScroller'Class) return Natural is
     (Integer'Max (0, Natural (S.Lines.Length) - S.Height));

   function Last_Column (S : TScroller'Class) return Natural is
     (Integer'Max (0, S.Longest - S.Width));

   --  The bars, moved by the mouse, say where the text is.
   procedure Follow_Bars (S : in out TScroller'Class) is
   begin
      if S.Down /= null then
         S.Down.SetRange (0, Last_Line (S));
         S.First_Line := S.Down.Value;
      end if;
      if S.Across /= null then
         S.Across.SetRange (0, Last_Column (S));
         S.Left_Column := S.Across.Value;
      end if;
   end Follow_Bars;

   procedure Move (S : in out TScroller'Class; Column, Line : Integer) is
   begin
      S.Left_Column :=
        Integer'Max (0, Integer'Min (Column, Last_Column (S)));
      S.First_Line := Integer'Max (0, Integer'Min (Line, Last_Line (S)));
      if S.Across /= null then
         S.Across.SetRange (0, Last_Column (S));
         S.Across.SetValue (S.Left_Column);
      end if;
      if S.Down /= null then
         S.Down.SetRange (0, Last_Line (S));
         S.Down.SetValue (S.First_Line);
      end if;
   end Move;

   overriding procedure Draw (S : in out TScroller; P : TPainter) is
   begin
      Follow_Bars (S);
      FillRect (P, 0, 0, S.Width, S.Height, ' ', Black, Cyan);
      for Row in 0 .. S.Height - 1 loop
         declare
            I : constant Positive := S.First_Line + Row + 1;
         begin
            exit when I > Natural (S.Lines.Length);
            declare
               Line : constant Wide_Wide_String :=
                 To_Wide_Wide_String (S.Lines (I));
            begin
               if Line'Length > S.Left_Column then
                  WriteStr (P, 0, Row,
                            Line (Line'First + S.Left_Column .. Line'Last),
                            (if P.Focused then White else Black), Cyan);
               end if;
            end;
         end;
      end loop;
   end Draw;

   overriding procedure HandleEvent (S : in out TScroller; E : in out TEvent)
   is
      Column : Integer;
      Line   : Integer;
   begin
      Follow_Bars (S);
      Column := S.Left_Column;
      Line := S.First_Line;
      if E.What = evMouseWheel then
         Line := Line + 3 * E.Wheel;
      elsif E.What = evKeyDown and then not E.Alt then
         case E.KeyCode is
            when kbUp    => Line := Line - 1;
            when kbDown  => Line := Line + 1;
            when kbLeft  => Column := Column - 1;
            when kbRight => Column := Column + 1;
            when kbPgUp  => Line := Line - S.Height;
            when kbPgDn  => Line := Line + S.Height;
            when kbHome  => Line := 0; Column := 0;
            when kbEnd   => Line := Last_Line (S);
            when others  => return;
         end case;
      else
         return;
      end if;
      Move (S, Column, Line);
      E.What := evNothing;
   end HandleEvent;

   overriding function Selectable (S : TScroller) return Boolean is
      pragma Unreferenced (S);
   begin
      return True;
   end Selectable;

   function NewScroller (X, Y : Integer; Width, Height : Positive)
     return PScroller is
   begin
      return S : constant PScroller := new TScroller do
         S.SetBounds (X, Y, Width, Height);
      end return;
   end NewScroller;

   procedure SetScrollBars (S : in out TScroller'Class;
                            Horizontal, Vertical : PScrollBar) is
      Hold : Locking.Guard (Changes => True);
   begin
      S.Across := Horizontal;
      S.Down := Vertical;
      Move (S, S.Left_Column, S.First_Line);
   end SetScrollBars;

   procedure AddLine (S : in out TScroller'Class; Line : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      S.Lines.Append (To_Unbounded_Wide_Wide_String (Line));
      S.Longest := Natural'Max (S.Longest, Line'Length);
      Move (S, S.Left_Column, S.First_Line);
   end AddLine;

   procedure Clear (S : in out TScroller'Class) is
      Hold : Locking.Guard (Changes => True);
   begin
      S.Lines.Clear;
      S.Longest := 0;
      Move (S, 0, 0);
   end Clear;

   procedure ScrollTo (S : in out TScroller'Class; Column, Line : Integer) is
      Hold : Locking.Guard (Changes => True);
   begin
      Move (S, Column, Line);
   end ScrollTo;

   function TopLine (S : TScroller'Class) return Natural is
      Hold : Locking.Guard (Changes => False);
   begin
      return (if S.Down /= null then S.Down.Value else S.First_Line);
   end TopLine;

end Scrollers;
