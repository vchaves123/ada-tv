with Locking;

package body Dialogs is

   overriding procedure HandleEvent (D : in out TDialog; E : in out TEvent) is
   begin
      HandleEvent (TWindow (D), E);
      if E.What /= evKeyDown then
         return;
      end if;
      if E.KeyCode = kbEsc then
         E := (What => evCommand, Command => cmCancel, others => <>);
      elsif E.KeyCode = kbEnter then
         for F of D.Children loop
            if F.all in TButton'Class and then TButton (F.all).IsDefault then
               E := (What => evCommand, Command => TButton (F.all).Command,
                     others => <>);
               exit;
            end if;
         end loop;
      end if;
   end HandleEvent;

   function NewDialog (X, Y : Integer; Width, Height : Positive;
                       Title : Wide_Wide_String) return PDialog is
   begin
      return D : constant PDialog := new TDialog do
         D.X := X; D.Y := Y; D.Width := Width; D.Height := Height;
         D.Title := To_Unbounded_Wide_Wide_String (Title);
      end return;
   end NewDialog;

   --  TStaticText ----------------------------------------------------------

   overriding procedure Draw (V : in out TStaticText; P : TPainter) is
   begin
      WriteStr (P, 0, 0, To_Wide_Wide_String (V.Text), Black, LightGray);
   end Draw;

   function NewStaticText (X, Y : Integer; Text : Wide_Wide_String)
     return PStaticText is
   begin
      return new TStaticText'(X => X, Y => Y, Width => Text'Length, Height => 1,
                              Text => To_Unbounded_Wide_Wide_String (Text));
   end NewStaticText;

   procedure SetText (V : in out TStaticText'Class; Text : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Text := To_Unbounded_Wide_Wide_String (Text);
      V.Width := Text'Length;
   end SetText;

   function GetText (V : TStaticText'Class) return Wide_Wide_String is
      Hold : Locking.Guard (Changes => False);
   begin
      return To_Wide_Wide_String (V.Text);
   end GetText;

   --  TButton --------------------------------------------------------------

   function ButtonWidth (Title : Wide_Wide_String) return Natural is
     (Natural'Max (10, CStrLen (Title) + 5));

   overriding procedure Draw (V : in out TButton; P : TPainter) is
      T     : constant Wide_Wide_String := To_Wide_Wide_String (V.Title);
      Fg    : constant TColor :=
        (if P.Focused then White elsif V.IsDefault then LightCyan else Black);
      Shift : constant Natural := (if V.Pressed then 1 else 0);
      Wide  : constant Natural := V.Width - 1;
      Bg    : constant TColor := (if P.Focused then Blue else Green);
   begin
      FillRect (P, Shift, 0, Wide, 1, ' ', Fg, Bg);
      WriteCStr (P, Shift + (Wide - CStrLen (T)) / 2, 0, T, Fg, Yellow, Bg);
      if P.Focused then
         --  marks that are visible even without colors
         WriteStr (P, Shift, 0, "►", Fg, Bg);
         WriteStr (P, Shift + Wide - 1, 0, "◄", Fg, Bg);
      end if;
      if not V.Pressed then
         WriteStr (P, Wide, 0, "▄", Black, LightGray);
         FillRect (P, 1, 1, Wide, 1, '▀', Black, LightGray);
      end if;
   end Draw;

   procedure Fire (V : TButton; E : in out TEvent) is
   begin
      E := (What => evCommand, Command => V.Command, others => <>);
   end Fire;

   overriding procedure HandleEvent (V : in out TButton; E : in out TEvent) is
      Inside : constant Boolean := E.X in 0 .. V.Width - 1 and then E.Y = 0;
   begin
      case E.What is
         when evMouseDown | evMouseMove =>
            V.Pressed := Inside;
            E.What := evNothing;
         when evMouseUp =>
            --  only fires if released while still over the button
            if V.Pressed and then Inside then
               Fire (V, E);
            end if;
            V.Pressed := False;
         when evKeyDown =>
            if (E.Alt
                and then IsHotKey (To_Wide_Wide_String (V.Title), E.CharCode))
              or else (not E.Alt and then
                       (E.KeyCode = kbEnter
                        or else (E.KeyCode = kbChar and then E.CharCode = ' ')))
            then
               --  Enter and space only get here if the button has focus
               Fire (V, E);
            end if;
         when others => null;
      end case;
   end HandleEvent;

   overriding function Selectable (V : TButton) return Boolean is
      pragma Unreferenced (V);
   begin
      return True;
   end Selectable;

   function NewButton (X, Y : Integer; Title : Wide_Wide_String;
                       Command : Natural; IsDefault : Boolean := False)
     return PButton is
   begin
      return new TButton'(X => X, Y => Y,
                          Width => ButtonWidth (Title),
                          Height => 2,
                          Title => To_Unbounded_Wide_Wide_String (Title),
                          Command => Command, IsDefault => IsDefault,
                          Pressed => False);
   end NewButton;

   procedure SetTitle (V : in out TButton'Class; Title : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Title := To_Unbounded_Wide_Wide_String (Title);
      V.Width := ButtonWidth (Title);
   end SetTitle;

   --  TInputLine -----------------------------------------------------------

   overriding procedure Draw (V : in out TInputLine; P : TPainter) is
      T : constant Wide_Wide_String := To_Wide_Wide_String (V.Data);
      C : Wide_Wide_Character;
   begin
      if V.CurPos < V.FirstPos then
         V.FirstPos := V.CurPos;
      elsif V.CurPos >= V.FirstPos + V.Width then
         V.FirstPos := V.CurPos - V.Width + 1;
      end if;
      for Col in 0 .. V.Width - 1 loop
         declare
            I : constant Natural := V.FirstPos + Col;
         begin
            C := (if I >= T'Length then ' ' elsif V.Password then '*'
                  else T (T'First + I));
            if P.Focused and then I = V.CurPos then
               WriteStr (P, Col, 0, (1 => C), Blue, White);
            else
               WriteStr (P, Col, 0, (1 => C), White, Blue);
            end if;
         end;
      end loop;
   end Draw;

   overriding procedure HandleEvent (V : in out TInputLine; E : in out TEvent)
   is
      N : constant Natural := Length (V.Data);
   begin
      if E.What = evMouseDown then
         V.CurPos := Natural'Min (N, V.FirstPos + Natural'Max (0, E.X));
         E.What := evNothing;
         return;
      elsif E.What /= evKeyDown or else E.Alt then
         return;
      end if;
      case E.KeyCode is
         when kbChar =>
            if N < V.MaxLen then
               Insert (V.Data, V.CurPos + 1, (1 => E.CharCode));
               V.CurPos := V.CurPos + 1;
            end if;
         when kbBack =>
            if V.CurPos > 0 then
               Delete (V.Data, V.CurPos, V.CurPos);
               V.CurPos := V.CurPos - 1;
            end if;
         when kbDel =>
            if V.CurPos < N then
               Delete (V.Data, V.CurPos + 1, V.CurPos + 1);
            end if;
         when kbLeft  => V.CurPos := Integer'Max (0, V.CurPos - 1);
         when kbRight => V.CurPos := Natural'Min (N, V.CurPos + 1);
         when kbHome  => V.CurPos := 0;
         when kbEnd   => V.CurPos := N;
         when others  => return;
      end case;
      E.What := evNothing;
   end HandleEvent;

   overriding function Selectable (V : TInputLine) return Boolean is
      pragma Unreferenced (V);
   begin
      return True;
   end Selectable;

   function NewInputLine (X, Y : Integer; Width : Positive;
                          MaxLen : Positive := 255; Password : Boolean := False)
     return PInputLine is
   begin
      return new TInputLine'(X => X, Y => Y, Width => Width, Height => 1,
                             Data => Null_Unbounded_Wide_Wide_String,
                             CurPos => 0, FirstPos => 0, MaxLen => MaxLen,
                             Password => Password);
   end NewInputLine;

   function GetData (V : TInputLine'Class) return Wide_Wide_String is
      Hold : Locking.Guard (Changes => False);
   begin
      return To_Wide_Wide_String (V.Data);
   end GetData;

   procedure SetData (V : in out TInputLine'Class; Data : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
      N : constant Natural := Natural'Min (Data'Length, V.MaxLen);
   begin
      V.Data := To_Unbounded_Wide_Wide_String
        (Data (Data'First .. Data'First + N - 1));
      V.CurPos := N;
      V.FirstPos := 0;
   end SetData;

   --  TCluster -------------------------------------------------------------

   overriding procedure Draw (V : in out TCluster; P : TPainter) is
      Self : TCluster'Class renames TCluster'Class (V);
   begin
      FillRect (P, 0, 0, V.Width, V.Height, ' ', Black, Cyan);
      for I in 1 .. Natural (V.Strings.Length) loop
         declare
            Here : constant Boolean := P.Focused and then I = V.Sel;
            Fg   : constant TColor := (if Here then White else Black);
            Bg   : constant TColor := (if Here then Green else Cyan);
         begin
            FillRect (P, 0, I - 1, V.Width, 1, ' ', Fg, Bg);
            WriteStr (P, 1, I - 1, Self.Box (I), Fg, Bg);
            WriteCStr (P, 5, I - 1, V.Strings (I), Fg, Yellow, Bg);
         end;
      end loop;
   end Draw;

   overriding procedure HandleEvent (V : in out TCluster; E : in out TEvent) is
      Self : TCluster'Class renames TCluster'Class (V);
      N    : constant Natural := Natural (V.Strings.Length);
   begin
      if E.What = evMouseDown then
         if E.Y in 0 .. N - 1 then
            V.Sel := E.Y + 1;
            Self.Press (V.Sel);
         end if;
         E.What := evNothing;
      elsif E.What = evKeyDown and then E.Alt then
         for I in 1 .. N loop
            if IsHotKey (V.Strings (I), E.CharCode) then
               V.Sel := I;
               Self.Press (I);
               E := (others => <>);
               --  tells the group to move the focus here
               E.What := evCommand;
               exit;
            end if;
         end loop;
      elsif E.What = evKeyDown and then N > 0 then
         if E.KeyCode = kbUp then
            V.Sel := (if V.Sel = 1 then N else V.Sel - 1);
         elsif E.KeyCode = kbDown then
            V.Sel := (if V.Sel = N then 1 else V.Sel + 1);
         elsif E.KeyCode = kbChar and then E.CharCode = ' ' then
            Self.Press (V.Sel);
         else
            return;
         end if;
         E.What := evNothing;
      end if;
   end HandleEvent;

   overriding function Selectable (V : TCluster) return Boolean is
      pragma Unreferenced (V);
   begin
      return True;
   end Selectable;

   overriding function Mark (V : TCheckBoxes; Item : Positive) return Boolean is
      Hold : Locking.Guard (Changes => False);
   begin
      return (V.Value / 2 ** (Item - 1)) mod 2 = 1;
   end Mark;

   overriding procedure Press (V : in out TCheckBoxes; Item : Positive) is
      Hold : Locking.Guard (Changes => True);
   begin
      if V.Mark (Item) then
         V.Value := V.Value - 2 ** (Item - 1);
      else
         V.Value := V.Value + 2 ** (Item - 1);
      end if;
   end Press;

   overriding function Box (V : TCheckBoxes; Item : Positive)
     return Wide_Wide_String is
     (if V.Mark (Item) then "[X]" else "[ ]");

   overriding function Mark (V : TRadioButtons; Item : Positive)
     return Boolean is
      Hold : Locking.Guard (Changes => False);
   begin
      return V.Value = Item;
   end Mark;

   overriding procedure Press (V : in out TRadioButtons; Item : Positive) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Value := Item;
   end Press;

   overriding function Box (V : TRadioButtons; Item : Positive)
     return Wide_Wide_String is
     (if V.Mark (Item) then "(•)" else "( )");

   function NewCheckBoxes (X, Y : Integer; Width : Positive;
                           Strings : StringVectors.Vector) return PCheckBoxes is
   begin
      return new TCheckBoxes'(X => X, Y => Y, Width => Width,
                              Height => Natural (Strings.Length),
                              Strings => Strings, Sel => 1, Value => 0);
   end NewCheckBoxes;

   function NewRadioButtons (X, Y : Integer; Width : Positive;
                             Strings : StringVectors.Vector)
     return PRadioButtons is
   begin
      return new TRadioButtons'(X => X, Y => Y, Width => Width,
                                Height => Natural (Strings.Length),
                                Strings => Strings, Sel => 1, Value => 1);
   end NewRadioButtons;

   function Selected (V : TRadioButtons'Class) return Positive is
      Hold : Locking.Guard (Changes => False);
   begin
      return V.Value;
   end Selected;

   procedure SetMark (V : in out TCluster'Class; Item : Positive;
                      Value : Boolean) is
      Hold : Locking.Guard (Changes => True);
   begin
      if Item > Natural (V.Strings.Length) or else V.Mark (Item) = Value then
         return;
      end if;
      --  only check boxes can be unmarked
      if Value or else V in TCheckBoxes'Class then
         V.Press (Item);
      end if;
   end SetMark;

   --  TListBox -------------------------------------------------------------

   overriding procedure Draw (V : in out TListBox; P : TPainter) is
      N : constant Natural := Natural (V.List.Length);
   begin
      FillRect (P, 0, 0, V.Width, V.Height, ' ', Black, Cyan);
      for Row in 0 .. V.Height - 1 loop
         declare
            I    : constant Positive := V.TopItem + Row;
            Fg   : TColor := Black;
            Bg   : TColor := Cyan;
            Left : Natural := 1;      --  column of the item text
         begin
            exit when I > N;
            if I = V.Item then
               --  green only with the focus, so it shows where Tab is
               Fg := (if P.Focused then White else Black);
               Bg := (if P.Focused then Green else LightGray);
               FillRect (P, 0, Row, V.Width - 1, 1, ' ', Fg, Bg);
            end if;
            if V.Multiple then
               WriteStr (P, 1, Row,
                         (if V.IsSelected (I) then "[X]" else "[ ]"), Fg, Bg);
               Left := 5;
            end if;
            WriteStr (P, Left, Row, V.List (I), Fg, Bg);
         end;
      end loop;
      DrawScrollBar (P, V.Width - 1, V.Height, V.Item, N);
   end Draw;

   procedure FocusItem (V : in out TListBox'Class; Item : Integer) is
      Hold : Locking.Guard (Changes => True);
      N : constant Natural := Natural (V.List.Length);
   begin
      if N = 0 then
         return;
      end if;
      V.Item := Integer'Max (1, Integer'Min (N, Item));
      if V.Item < V.TopItem then
         V.TopItem := V.Item;
      elsif V.Item >= V.TopItem + V.Height then
         V.TopItem := V.Item - V.Height + 1;
      end if;
   end FocusItem;

   procedure Toggle (V : in out TListBox; Item : Positive) is
   begin
      SetSelected (V, Item, not IsSelected (V, Item));
   end Toggle;

   overriding procedure HandleEvent (V : in out TListBox; E : in out TEvent) is
   begin
      if E.What in evMouseMove | evMouseUp and then V.Dragging then
         FocusItem (V, ScrollBarTarget
                         (Integer'Max (1, Integer'Min (E.Y, V.Height - 2)),
                          V.Height, V.Item, Natural (V.List.Length)));
         V.Dragging := E.What /= evMouseUp;
      elsif E.What = evMouseWheel then
         WheelScroll (E.Wheel, V.Height, Natural (V.List.Length),
                      V.Item, V.TopItem);
      elsif E.What = evMouseDown then
         if E.X = V.Width - 1 then
            --  the arrows move one item; the rest of the bar jumps and drags
            FocusItem (V, ScrollBarTarget
                            (E.Y, V.Height, V.Item, Natural (V.List.Length)));
            V.Dragging := E.Y in 1 .. V.Height - 2;
         elsif V.TopItem + E.Y <= Natural (V.List.Length) then
            FocusItem (V, V.TopItem + E.Y);
            if V.Multiple then
               Toggle (V, V.Item);
            end if;
         end if;
      elsif E.What = evKeyDown and then not E.Alt then
         case E.KeyCode is
            when kbUp   => FocusItem (V, V.Item - 1);
            when kbDown => FocusItem (V, V.Item + 1);
            when kbPgUp => FocusItem (V, V.Item - V.Height);
            when kbPgDn => FocusItem (V, V.Item + V.Height);
            when kbHome => FocusItem (V, 1);
            when kbEnd  => FocusItem (V, Natural (V.List.Length));
            when kbChar =>
               if not V.Multiple or else E.CharCode /= ' '
                 or else V.List.Is_Empty
               then
                  return;
               end if;
               Toggle (V, V.Item);
            when others => return;
         end case;
      else
         return;
      end if;
      E.What := evNothing;
   end HandleEvent;

   overriding function Selectable (V : TListBox) return Boolean is
      pragma Unreferenced (V);
   begin
      return True;
   end Selectable;

   function NewListBox (X, Y : Integer; Width, Height : Positive;
                        List : StringVectors.Vector;
                        Multiple : Boolean := False) return PListBox is
   begin
      return new TListBox'(X => X, Y => Y, Width => Width, Height => Height,
                           List => List, Item => 1, TopItem => 1,
                           Multiple => Multiple, Marks => ItemSets.Empty_Set,
                           Dragging => False);
   end NewListBox;

   procedure NewList (V : in out TListBox'Class; List : StringVectors.Vector) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.List := List;
      V.Item := 1;
      V.TopItem := 1;
      V.Marks.Clear;
   end NewList;

   procedure AddItem (V : in out TListBox'Class; Item : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.List.Append (Item);
   end AddItem;

   function FocusedItem (V : TListBox'Class) return Natural is
      Hold : Locking.Guard (Changes => False);
   begin
      return (if V.List.Is_Empty then 0 else V.Item);
   end FocusedItem;

   function ItemText (V : TListBox'Class; Item : Positive)
     return Wide_Wide_String is
      Hold : Locking.Guard (Changes => False);
   begin
      return V.List (Item);
   end ItemText;

   function ItemCount (V : TListBox'Class) return Natural is
      Hold : Locking.Guard (Changes => False);
   begin
      return Natural (V.List.Length);
   end ItemCount;

   function IsSelected (V : TListBox'Class; Item : Positive) return Boolean is
      Hold : Locking.Guard (Changes => False);
   begin
      return V.Marks.Contains (Item);
   end IsSelected;

   procedure SetSelected (V : in out TListBox'Class; Item : Positive;
                          Value : Boolean) is
      Hold : Locking.Guard (Changes => True);
   begin
      if Item > Natural (V.List.Length) then
         return;
      elsif Value then
         V.Marks.Include (Item);
      else
         V.Marks.Exclude (Item);
      end if;
   end SetSelected;

end Dialogs;
