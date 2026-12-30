with Ada.Characters.Conversions; use Ada.Characters.Conversions;
with Ada.Directories;
with Ada.Streams.Stream_IO;
with Ada.Strings.UTF_Encoding.Wide_Wide_Strings;
with Locking;

package body Editors is

   LF  : constant Wide_Wide_Character := Wide_Wide_Character'Val (10);
   CR  : constant Wide_Wide_Character := Wide_Wide_Character'Val (13);
   Tab : constant Wide_Wide_Character := Wide_Wide_Character'Val (9);

   Clipboard : Unbounded_Wide_Wide_String;

   function Before (A, B : TPlace) return Boolean is
     (A.Line < B.Line or else (A.Line = B.Line and then A.Column < B.Column));

   --  There is always at least one line.
   procedure Ensure (V : in out TEditor'Class) is
   begin
      if V.Lines.Is_Empty then
         V.Lines.Append (Null_Unbounded_Wide_Wide_String);
      end if;
   end Ensure;

   function Line_Length (V : TEditor'Class; Line : Positive) return Natural is
     (if Line <= Natural (V.Lines.Length) then Length (V.Lines.Element (Line))
      else 0);

   function Last_Line (V : TEditor'Class) return Positive is
     (Positive'Max (1, Natural (V.Lines.Length)));

   --  The two ends of the selection, in order.
   procedure Ends (V : TEditor'Class; First, Last : out TPlace) is
   begin
      if Before (V.Anchor, V.Cursor) then
         First := V.Anchor;
         Last := V.Cursor;
      else
         First := V.Cursor;
         Last := V.Anchor;
      end if;
   end Ends;

   function Selection (V : TEditor'Class) return Wide_Wide_String is
      First, Last : TPlace;
      Result      : Unbounded_Wide_Wide_String;
   begin
      if not V.Selected then
         return "";
      end if;
      Ends (V, First, Last);
      for L in First.Line .. Last.Line loop
         declare
            Line : constant Unbounded_Wide_Wide_String := V.Lines.Element (L);
            From : constant Positive :=
              (if L = First.Line then First.Column + 1 else 1);
            To   : constant Natural :=
              (if L = Last.Line then Last.Column else Length (Line));
         begin
            if L > First.Line then
               Append (Result, LF);
            end if;
            Append (Result, Slice (Line, From, To));
         end;
      end loop;
      return To_Wide_Wide_String (Result);
   end Selection;

   procedure Remember (V : in out TEditor'Class) is
   begin
      V.Undo.Append ((V.Lines, V.Cursor));
      if Natural (V.Undo.Length) > 100 then
         V.Undo.Delete_First;
      end if;
   end Remember;

   procedure Drop_Selection (V : in out TEditor'Class) is
   begin
      V.Selected := False;
      V.Selecting := False;
   end Drop_Selection;

   procedure Erase_Selection (V : in out TEditor'Class) is
      First, Last : TPlace;
   begin
      if not V.Selected then
         return;
      end if;
      Ends (V, First, Last);
      declare
         Head : constant Unbounded_Wide_Wide_String :=
           V.Lines.Element (First.Line);
         Tail : constant Unbounded_Wide_Wide_String :=
           V.Lines.Element (Last.Line);
      begin
         V.Lines.Replace_Element
           (First.Line,
            Unbounded_Slice (Head, 1, First.Column)
            & Unbounded_Slice (Tail, Last.Column + 1, Length (Tail)));
         for L in First.Line + 1 .. Last.Line loop
            V.Lines.Delete (First.Line + 1);
         end loop;
      end;
      V.Cursor := First;
      V.Changed := True;
      Drop_Selection (V);
   end Erase_Selection;

   --  Inserts at the cursor; carriage returns are dropped.
   procedure Put (V : in out TEditor'Class; Text : Wide_Wide_String) is
      Line  : constant Unbounded_Wide_Wide_String :=
        V.Lines.Element (V.Cursor.Line);
      Tail  : constant Unbounded_Wide_Wide_String :=
        Unbounded_Slice (Line, V.Cursor.Column + 1, Length (Line));
      Piece : Unbounded_Wide_Wide_String :=
        Unbounded_Slice (Line, 1, V.Cursor.Column);
      At_Line : Positive := V.Cursor.Line;
   begin
      for C of Text loop
         if C = LF then
            V.Lines.Replace_Element (At_Line, Piece);
            Piece := Null_Unbounded_Wide_Wide_String;
            At_Line := At_Line + 1;
            V.Lines.Insert (At_Line, Piece);
         elsif C = Tab then
            Append (Piece, "   ");
         elsif C /= CR then
            Append (Piece, C);
         end if;
      end loop;
      V.Cursor := (At_Line, Length (Piece));
      V.Lines.Replace_Element (At_Line, Piece & Tail);
      V.Changed := True;
   end Put;

   --  Keeps the cursor inside the text and visible.
   procedure Show_Cursor (V : in out TEditor'Class) is
   begin
      V.Cursor.Line := Positive'Min (V.Cursor.Line, Last_Line (V));
      V.Cursor.Column :=
        Natural'Min (V.Cursor.Column, Line_Length (V, V.Cursor.Line));
      if V.Cursor.Line < V.Top then
         V.Top := V.Cursor.Line;
      elsif V.Cursor.Line >= V.Top + V.Height then
         V.Top := V.Cursor.Line - V.Height + 1;
      end if;
      if V.Cursor.Column < V.Left then
         V.Left := V.Cursor.Column;
      elsif V.Cursor.Column >= V.Left + V.Width then
         V.Left := V.Cursor.Column - V.Width + 1;
      end if;
      if V.Bar /= null then
         V.Bar.SetRange (1, Last_Line (V));
         V.Bar.SetValue (V.Cursor.Line);
         V.Bar_Seen := V.Bar.Value;
      end if;
   end Show_Cursor;

   procedure SetText (V : in out TEditor'Class; Text : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Lines.Clear;
      Ensure (V);
      V.Cursor := (1, 0);
      V.Top := 1;
      V.Left := 0;
      Drop_Selection (V);
      Put (V, Text);
      V.Cursor := (1, 0);
      V.Undo.Clear;
      V.Typing := False;
      V.Changed := False;
      Show_Cursor (V);
   end SetText;

   function GetText (V : TEditor'Class) return Wide_Wide_String is
      Hold   : Locking.Guard (Changes => False);
      Result : Unbounded_Wide_Wide_String;
   begin
      for L in 1 .. Natural (V.Lines.Length) loop
         if L > 1 then
            Append (Result, LF);
         end if;
         Append (Result, V.Lines.Element (L));
      end loop;
      return To_Wide_Wide_String (Result);
   end GetText;

   procedure InsertText (V : in out TEditor'Class; Text : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      Ensure (V);
      Remember (V);
      Erase_Selection (V);
      Put (V, Text);
      V.Typing := False;
      Show_Cursor (V);
   end InsertText;

   function Modified (V : TEditor'Class) return Boolean is (V.Changed);
   function CursorLine (V : TEditor'Class) return Positive is (V.Cursor.Line);
   function CursorColumn (V : TEditor'Class) return Positive is
     (V.Cursor.Column + 1);

   procedure SetScrollBar (V : in out TEditor'Class; Bar : PScrollBar) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Bar := Bar;
      Ensure (V);
      Show_Cursor (V);
   end SetScrollBar;

   --  The scroll bar moved by the mouse takes the cursor with it.
   procedure Follow_Bar (V : in out TEditor'Class) is
   begin
      if V.Bar /= null and then V.Bar.Value /= V.Bar_Seen then
         V.Cursor.Line := Positive'Max (1, V.Bar.Value);
         Show_Cursor (V);
      end if;
   end Follow_Bar;

   overriding procedure Draw (V : in out TEditor; P : TPainter) is
      First, Last : TPlace;
   begin
      Ensure (V);
      Follow_Bar (V);
      --  the view may have changed size
      if V.Cursor.Line >= V.Top + V.Height then
         V.Top := V.Cursor.Line - V.Height + 1;
      end if;
      Ends (V, First, Last);
      FillRect (P, 0, 0, V.Width, V.Height, ' ', Yellow, Blue);
      for Row in 0 .. V.Height - 1 loop
         declare
            L : constant Positive := V.Top + Row;
         begin
            exit when L > Natural (V.Lines.Length);
            declare
               Line : constant Wide_Wide_String :=
                 To_Wide_Wide_String (V.Lines.Element (L));
            begin
               for Col in 0 .. V.Width - 1 loop
                  declare
                     I    : constant Natural := V.Left + Col;
                     Here : constant TPlace := (L, I);
                     Mark : constant Boolean :=
                       V.Selected and then not Before (Here, First)
                       and then Before (Here, Last);
                     Ch   : constant Wide_Wide_Character :=
                       (if I < Line'Length then Line (Line'First + I)
                        else ' ');
                  begin
                     WriteStr (P, Col, Row, (1 => Ch),
                               (if Mark then Blue else Yellow),
                               (if Mark then LightGray else Blue));
                  end;
               end loop;
            end;
         end;
      end loop;
      if P.Focused then
         PlaceCursor (P, V.Cursor.Column - V.Left, V.Cursor.Line - V.Top);
      end if;
   end Draw;

   --  Moves the cursor, extending the selection when Ctrl+B is on.
   procedure Moved (V : in out TEditor'Class) is
   begin
      Show_Cursor (V);
      V.Typing := False;
      if V.Selecting then
         V.Selected := V.Cursor /= V.Anchor;
      else
         V.Selected := False;
      end if;
   end Moved;

   procedure Control (V : in out TEditor'Class; Letter : Wide_Wide_Character;
                      Used : out Boolean) is
   begin
      Used := True;
      case Letter is
         when 'a' =>
            V.Anchor := (1, 0);
            V.Cursor := (Last_Line (V), Line_Length (V, Last_Line (V)));
            V.Selecting := False;
            V.Selected := V.Cursor /= V.Anchor;
            Show_Cursor (V);
         when 'b' =>
            V.Selecting := not V.Selecting;
            if V.Selecting then
               V.Anchor := V.Cursor;
               V.Selected := False;
            end if;
         when 'c' | 'x' =>
            if V.Selected then
               Clipboard := To_Unbounded_Wide_Wide_String (Selection (V));
               if Letter = 'x' then
                  Remember (V);
                  Erase_Selection (V);
                  Show_Cursor (V);
               else
                  V.Selecting := False;
               end if;
            end if;
            V.Typing := False;
         when 'v' =>
            V.InsertText (To_Wide_Wide_String (Clipboard));
         when 'y' =>
            Remember (V);
            Drop_Selection (V);
            if Natural (V.Lines.Length) > 1 then
               V.Lines.Delete (V.Cursor.Line);
            else
               V.Lines.Replace_Element (1, Null_Unbounded_Wide_Wide_String);
            end if;
            V.Cursor.Column := 0;
            V.Changed := True;
            V.Typing := False;
            Show_Cursor (V);
         when 'z' =>
            if not V.Undo.Is_Empty then
               declare
                  Back : constant TSnapshot := V.Undo.Last_Element;
               begin
                  V.Undo.Delete_Last;
                  V.Lines := Back.Lines;
                  V.Cursor := Back.Cursor;
               end;
               Drop_Selection (V);
               V.Changed := True;
               V.Typing := False;
               Show_Cursor (V);
            end if;
         when others =>
            Used := False;
      end case;
   end Control;

   overriding procedure HandleEvent (V : in out TEditor; E : in out TEvent) is
      Used : Boolean := True;

      --  place under the mouse
      function Pointed return TPlace is
         L : constant Positive :=
           Positive'Min (Integer'Max (1, V.Top + E.Y), Last_Line (V));
      begin
         return (L, Natural'Min (Integer'Max (0, V.Left + E.X),
                                 Line_Length (V, L)));
      end Pointed;
   begin
      Ensure (V);
      Follow_Bar (V);
      case E.What is
         when evMouseDown =>
            V.Cursor := Pointed;
            V.Anchor := V.Cursor;
            V.Selecting := False;
            V.Selected := False;
            V.Typing := False;
         when evMouseMove | evMouseUp =>
            V.Cursor := Pointed;
            V.Selected := V.Cursor /= V.Anchor;
            Show_Cursor (V);
         when evMouseWheel =>
            V.Top := Integer'Max
              (1, Integer'Min (Last_Line (V), V.Top + 3 * E.Wheel));
            V.Cursor.Line := Integer'Max
              (V.Top, Integer'Min (V.Cursor.Line, V.Top + V.Height - 1));
            Moved (V);
         when evKeyDown =>
            if E.Alt then
               return;
            end if;
            case E.KeyCode is
               when kbCtrl => Control (V, E.CharCode, Used);
               when kbChar | kbEnter | kbTab =>
                  if not V.Typing or else E.KeyCode /= kbChar then
                     Remember (V);
                  end if;
                  Erase_Selection (V);
                  Put (V, (1 => (case E.KeyCode is
                                    when kbEnter => LF,
                                    when kbTab   => Tab,
                                    when others  => E.CharCode)));
                  V.Typing := E.KeyCode = kbChar;
                  Show_Cursor (V);
               when kbBack | kbDel =>
                  Remember (V);
                  if not V.Selected then
                     --  selects what goes away
                     V.Anchor := V.Cursor;
                     if E.KeyCode = kbBack then
                        if V.Cursor.Column > 0 then
                           V.Anchor.Column := V.Cursor.Column - 1;
                        elsif V.Cursor.Line > 1 then
                           V.Anchor :=
                             (V.Cursor.Line - 1,
                              Line_Length (V, V.Cursor.Line - 1));
                        end if;
                     elsif V.Cursor.Column < Line_Length (V, V.Cursor.Line) then
                        V.Anchor.Column := V.Cursor.Column + 1;
                     elsif V.Cursor.Line < Last_Line (V) then
                        V.Anchor := (V.Cursor.Line + 1, 0);
                     end if;
                     V.Selected := V.Anchor /= V.Cursor;
                  end if;
                  Erase_Selection (V);
                  V.Typing := False;
                  Show_Cursor (V);
               when kbLeft =>
                  if V.Cursor.Column > 0 then
                     V.Cursor.Column := V.Cursor.Column - 1;
                  elsif V.Cursor.Line > 1 then
                     V.Cursor := (V.Cursor.Line - 1,
                                  Line_Length (V, V.Cursor.Line - 1));
                  end if;
                  Moved (V);
               when kbRight =>
                  if V.Cursor.Column < Line_Length (V, V.Cursor.Line) then
                     V.Cursor.Column := V.Cursor.Column + 1;
                  elsif V.Cursor.Line < Last_Line (V) then
                     V.Cursor := (V.Cursor.Line + 1, 0);
                  end if;
                  Moved (V);
               when kbUp =>
                  V.Cursor.Line := Integer'Max (1, V.Cursor.Line - 1);
                  Moved (V);
               when kbDown =>
                  V.Cursor.Line := V.Cursor.Line + 1;
                  Moved (V);
               when kbPgUp =>
                  V.Cursor.Line := Integer'Max (1, V.Cursor.Line - V.Height);
                  Moved (V);
               when kbPgDn =>
                  V.Cursor.Line := V.Cursor.Line + V.Height;
                  Moved (V);
               when kbHome =>
                  V.Cursor.Column := 0;
                  Moved (V);
               when kbEnd =>
                  V.Cursor.Column := Line_Length (V, V.Cursor.Line);
                  Moved (V);
               when others => Used := False;
            end case;
         when others => Used := False;
      end case;
      if Used then
         E.What := evNothing;
      end if;
   end HandleEvent;

   overriding function Selectable (V : TEditor) return Boolean is
      pragma Unreferenced (V);
   begin
      return True;
   end Selectable;

   function NewEditor (X, Y : Integer; Width, Height : Positive)
     return PEditor is
   begin
      return V : constant PEditor := new TEditor do
         V.SetBounds (X, Y, Width, Height);
         Ensure (V.all);
      end return;
   end NewEditor;

   overriding procedure HandleEvent (V : in out TMemo; E : in out TEvent) is
   begin
      if E.What = evKeyDown and then E.KeyCode in kbTab | kbShiftTab then
         return;
      end if;
      TEditor (V).HandleEvent (E);
   end HandleEvent;

   function NewMemo (X, Y : Integer; Width, Height : Positive) return PMemo is
   begin
      return V : constant PMemo := new TMemo do
         V.SetBounds (X, Y, Width, Height);
         Ensure (V.all);
      end return;
   end NewMemo;

   --  TFileEditor ----------------------------------------------------------

   function FileName (V : TFileEditor'Class) return Wide_Wide_String is
     (To_Wide_Wide_String (V.Name));

   function UTF8 (Name : Wide_Wide_String) return String is
     (Ada.Strings.UTF_Encoding.Wide_Wide_Strings.Encode (Name));

   function Load (V : in out TFileEditor'Class; Name : Wide_Wide_String)
     return Boolean is
      use Ada.Streams;
      Path : constant String := UTF8 (Name);
   begin
      V.Name := To_Unbounded_Wide_Wide_String (Name);
      if not Ada.Directories.Exists (Path) then
         V.SetText ("");
         return True;
      end if;
      declare
         File : Stream_IO.File_Type;
         Size : constant Natural := Natural (Ada.Directories.Size (Path));
         type Bytes_Access is access String;
         Bytes : constant Bytes_Access := new String (1 .. Size);
      begin
         Stream_IO.Open (File, Stream_IO.In_File, Path);
         String'Read (Stream_IO.Stream (File), Bytes.all);
         Stream_IO.Close (File);
         V.SetText
           (Ada.Strings.UTF_Encoding.Wide_Wide_Strings.Decode (Bytes.all));
      end;
      return True;
   exception
      when others =>
         V.Name := Null_Unbounded_Wide_Wide_String;
         V.SetText ("");
         return False;
   end Load;

   function Save (V : in out TFileEditor'Class) return Boolean is
      use Ada.Streams;
      File : Stream_IO.File_Type;
   begin
      if Length (V.Name) = 0 then
         return False;
      end if;
      declare
         Bytes : constant String := UTF8 (V.GetText);
      begin
         Stream_IO.Create
           (File, Stream_IO.Out_File, UTF8 (To_Wide_Wide_String (V.Name)));
         String'Write (Stream_IO.Stream (File), Bytes);
         Stream_IO.Close (File);
      end;
      V.Changed := False;
      return True;
   exception
      when others => return False;
   end Save;

   function SaveAs (V : in out TFileEditor'Class; Name : Wide_Wide_String)
     return Boolean is
   begin
      V.Name := To_Unbounded_Wide_Wide_String (Name);
      return V.Save;
   end SaveAs;

   overriding procedure HandleEvent (V : in out TFileEditor;
                                     E : in out TEvent) is
   begin
      if E.What = evKeyDown and then E.KeyCode = kbCtrl
        and then E.CharCode = 's'
      then
         declare
            Saved : constant Boolean := V.Save;
            pragma Unreferenced (Saved);   --  the mark on the frame stays
         begin
            E.What := evNothing;
         end;
      else
         TEditor (V).HandleEvent (E);
      end if;
   end HandleEvent;

   --  TEditWindow ----------------------------------------------------------

   overriding procedure Draw (W : in out TEditWindow; P : TPainter) is
      function Image (N : Positive) return Wide_Wide_String is
         S : constant String := Positive'Image (N);
      begin
         return To_Wide_Wide_String (S (S'First + 1 .. S'Last));
      end Image;
   begin
      TWindow (W).Draw (P);
      WriteStr (P, 3, W.Height - 1,
                (if W.Text.Modified then " * " else " ")
                & Image (W.Text.CursorLine) & ":"
                & Image (W.Text.CursorColumn) & " ",
                Black, LightGray);
   end Draw;

   function NewEditWindow (X, Y : Integer; Width, Height : Positive;
                           Name : Wide_Wide_String) return PEditWindow is
      W    : constant PEditWindow := new TEditWindow;
      Text : constant PFileEditor := new TFileEditor;
      Bar  : constant PScrollBar :=
        NewScrollBar (Width - 1, 1, Positive'Max (1, Height - 2));
      Ok   : Boolean;
      pragma Unreferenced (Ok);     --  an unreadable file opens empty
   begin
      W.SetBounds (X, Y, Width, Height);
      W.SetTitle (Name);
      Text.SetBounds (1, 1, Width - 2, Height - 2);
      Text.SetGrowMode ((gfGrowHiX | gfGrowHiY => True, others => False));
      Bar.SetGrowMode
        ((gfGrowLoX | gfGrowHiX | gfGrowHiY => True, others => False));
      Ensure (Text.all);
      Ok := Text.Load (Name);
      W.Text := Text;
      W.Insert (Text);
      W.Insert (Bar);
      Text.SetScrollBar (Bar);
      return W;
   end NewEditWindow;

   function Editor (W : TEditWindow'Class) return PFileEditor is (W.Text);

end Editors;
