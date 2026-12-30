with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Vectors;
with Ada.Unchecked_Deallocation;
with Locking;
with System; use System;

--  The text is kept here, found by the address of the view, so that a task may
--  still write after the view has been disposed.
package body Terminals is

   package LineVectors is new Ada.Containers.Indefinite_Vectors
     (Positive, Wide_Wide_String);

   type TText is record
      Lines   : LineVectors.Vector;
      First   : Positive := 1;      --  older lines are dropped, not yet removed
      Chars   : Natural := 0;       --  kept, counting one for each line end
      BufSize : Positive := 1;
      Open    : Boolean := False;   --  the last line has no line end yet
      Top     : Positive := 1;      --  first visible line, counted from First
      Follow  : Boolean := True;    --  stay at the end
      Height  : Positive := 1;
   end record;

   type PText is access TText;

   procedure Free is new Ada.Unchecked_Deallocation (TText, PText);

   type TEntry is record
      Owner : Address;
      Text  : PText;
   end record;

   package EntryVectors is new Ada.Containers.Vectors (Positive, TEntry);

   function Count (S : PText) return Natural is
     (Natural (S.Lines.Length) - (S.First - 1));

   function LastTop (S : PText) return Positive is
     (Integer'Max (1, Count (S) - S.Height + 1));

   procedure ScrollTo (S : PText; Top : Integer) is
   begin
      S.Top := Integer'Max (1, Integer'Min (Top, LastTop (S)));
      S.Follow := S.Top = LastTop (S);
   end ScrollTo;

   procedure Trim (S : PText) is
      Dropped : Natural := 0;
   begin
      while S.Chars > S.BufSize and then Count (S) > 1 loop
         S.Chars := S.Chars - S.Lines.Element (S.First)'Length - 1;
         S.First := S.First + 1;
         Dropped := Dropped + 1;
      end loop;
      --  the same lines stay on screen
      if not S.Follow then
         S.Top := Integer'Max (1, S.Top - Dropped);
      end if;
      --  removing many at once is much cheaper than one by one
      if S.First > 1 and then S.First > Natural (S.Lines.Length) / 2 then
         S.Lines.Delete (1, Ada.Containers.Count_Type (S.First - 1));
         S.First := 1;
      end if;
   end Trim;

   procedure Add (S : PText; Piece : Wide_Wide_String) is
   begin
      if S.Open then
         declare
            Line : constant Wide_Wide_String := S.Lines.Last_Element & Piece;
         begin
            S.Lines.Replace_Element (S.Lines.Last_Index, Line);
         end;
      else
         S.Lines.Append (Piece);
         S.Chars := S.Chars + 1;
         S.Open := True;
      end if;
      S.Chars := S.Chars + Piece'Length;
   end Add;

   protected Store is
      procedure Register (Owner : Address; BufSize, Height : Positive);
      procedure Unregister (Owner : Address);
      procedure Write (Owner : Address; Text : Wide_Wide_String);
      procedure Clear (Owner : Address);
      procedure Draw (Owner : Address; P : TPainter;
                      Width, Height : Natural);
      procedure Handle (Owner : Address; E : in out TEvent;
                        Width, Height : Natural);
   private
      Entries : EntryVectors.Vector;
   end Store;

   protected body Store is

      function Find (Owner : Address) return PText is
      begin
         for I of Entries loop
            if I.Owner = Owner then
               return I.Text;
            end if;
         end loop;
         return null;
      end Find;

      --  Takes the height of the view, which changes with its window.
      procedure Fit (S : PText; Height : Positive) is
      begin
         S.Height := Height;
         S.Top := (if S.Follow then LastTop (S)
                   else Positive'Min (S.Top, LastTop (S)));
      end Fit;

      procedure Register (Owner : Address; BufSize, Height : Positive) is
         S : constant PText := new TText;
      begin
         S.BufSize := BufSize;
         S.Height := Height;
         Entries.Append ((Owner, S));
      end Register;

      procedure Unregister (Owner : Address) is
         S : PText;
      begin
         for I in 1 .. Natural (Entries.Length) loop
            if Entries (I).Owner = Owner then
               S := Entries (I).Text;
               Entries.Delete (I);
               Free (S);
               return;
            end if;
         end loop;
      end Unregister;

      procedure Write (Owner : Address; Text : Wide_Wide_String) is
         S     : constant PText := Find (Owner);
         Start : Positive := Text'First;
      begin
         if S = null then
            return;
         end if;
         for I in Text'Range loop
            if Text (I) = Wide_Wide_Character'Val (10) then
               Add (S, Text (Start .. I - 1));
               S.Open := False;
               Start := I + 1;
            end if;
         end loop;
         if Start <= Text'Last then
            Add (S, Text (Start .. Text'Last));
         end if;
         Trim (S);
      end Write;

      procedure Clear (Owner : Address) is
         S : constant PText := Find (Owner);
      begin
         if S /= null then
            S.Lines.Clear;
            S.First := 1;
            S.Chars := 0;
            S.Open := False;
            S.Top := 1;
            S.Follow := True;
         end if;
      end Clear;

      procedure Draw (Owner : Address; P : TPainter;
                      Width, Height : Natural) is
         S : constant PText := Find (Owner);
      begin
         if S = null or Height = 0 then
            return;
         end if;
         Fit (S, Height);
         FillRect (P, 0, 0, Width, S.Height, ' ', LightGray, Black);
         for Row in 0 .. S.Height - 1 loop
            exit when S.Top + Row > Count (S);
            declare
               Line : constant Wide_Wide_String :=
                 S.Lines.Element (S.First + S.Top + Row - 1);
            begin
               WriteStr (P, 0, Row,
                         Line (Line'First .. Line'First - 1 +
                               Natural'Min (Line'Length, Width - 1)),
                         LightGray, Black);
            end;
         end loop;
         DrawScrollBar (P, Width - 1, S.Height, S.Top, LastTop (S));
      end Draw;

      procedure Handle (Owner : Address; E : in out TEvent;
                        Width, Height : Natural) is
         S : constant PText := Find (Owner);
      begin
         if S = null or Height = 0 then
            return;
         end if;
         Fit (S, Height);
         case E.What is
            when evMouseWheel =>
               ScrollTo (S, S.Top + 3 * E.Wheel);
            when evMouseDown | evMouseMove =>
               if E.X /= Width - 1 then
                  return;
               end if;
               ScrollTo
                 (S, ScrollBarTarget (E.Y, S.Height, S.Top, LastTop (S)));
            when evKeyDown =>
               case E.KeyCode is
                  when kbUp   => ScrollTo (S, S.Top - 1);
                  when kbDown => ScrollTo (S, S.Top + 1);
                  when kbPgUp => ScrollTo (S, S.Top - S.Height);
                  when kbPgDn => ScrollTo (S, S.Top + S.Height);
                  when kbHome => ScrollTo (S, 1);
                  when kbEnd  => ScrollTo (S, LastTop (S));
                  when others => return;
               end case;
            when others =>
               return;
         end case;
         E.What := evNothing;
      end Handle;

   end Store;

   function NewTerminal (X, Y : Integer; Width, Height : Positive;
                         BufSize : Positive := 64 * 1024) return PTerminal is
      T : constant PTerminal :=
        new TTerminal'(TView with null record);
   begin
      T.SetBounds (X, Y, Width, Height);
      Store.Register (T.all'Address, BufSize, Height);
      return T;
   end NewTerminal;

   procedure Write (T : in out TTerminal'Class; Text : Wide_Wide_String) is
   begin
      Store.Write (T'Address, Text);
      Locking.Changed;
   end Write;

   procedure WriteLine (T : in out TTerminal'Class; Text : Wide_Wide_String) is
   begin
      T.Write (Text & Wide_Wide_Character'Val (10));
   end WriteLine;

   procedure Clear (T : in out TTerminal'Class) is
   begin
      Store.Clear (T'Address);
      Locking.Changed;
   end Clear;

   overriding procedure Draw (T : in out TTerminal; P : TPainter) is
   begin
      Store.Draw (T'Address, P, T.Width, T.Height);
   end Draw;

   overriding procedure HandleEvent (T : in out TTerminal; E : in out TEvent) is
   begin
      Store.Handle (T'Address, E, T.Width, T.Height);
   end HandleEvent;

   overriding function Selectable (T : TTerminal) return Boolean is
      pragma Unreferenced (T);
   begin
      return True;
   end Selectable;

   overriding procedure Done (T : in out TTerminal) is
   begin
      Store.Unregister (T'Address);
   end Done;

end Terminals;
