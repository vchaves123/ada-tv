with Ada.Containers.Ordered_Maps;
with Ada.Unchecked_Deallocation;
with Ada.Wide_Wide_Characters.Handling; use Ada.Wide_Wide_Characters.Handling;
with Locking;

package body Dialogs is

   function "<" (Left, Right : Wide_Wide_String) return Boolean;

   --  alphabetical order without regard to case
   function Alphabetical (Left, Right : Wide_Wide_String) return Boolean is
     (To_Lower (Left) < To_Lower (Right));

   function "<" (Left, Right : Wide_Wide_String) return Boolean is
   begin
      return Standard."<" (Left, Right);
   end "<";

   package Sorting is new StringVectors.Generic_Sorting (Alphabetical);

   --  THistoryWindow: the list opened by a history button.
   type THistoryWindow is new TDialog with record
      Field : PInputLine;
      List  : PListBox;
   end record;

   overriding procedure HandleEvent (D : in out THistoryWindow;
                                     E : in out TEvent);
   overriding function ClosesOutside (D : THistoryWindow) return Boolean;
   overriding function Closed (D : in out THistoryWindow; Command : Natural)
     return Natural;

   package History_Maps is new Ada.Containers.Ordered_Maps
     (Positive, StringVectors.Vector, "<", StringVectors."=");
   Histories : History_Maps.Map;

   Popup : PDialog;

   procedure RequestPopup (D : PDialog) is
   begin
      Popup := D;
   end RequestPopup;

   function TakePopup return PDialog is
      D : constant PDialog := Popup;
   begin
      Popup := null;
      return D;
   end TakePopup;

   function ClosesOutside (D : TDialog) return Boolean is
      pragma Unreferenced (D);
   begin
      return False;
   end ClosesOutside;

   function Closed (D : in out TDialog; Command : Natural) return Natural is
      pragma Unreferenced (D, Command);
   begin
      return 0;
   end Closed;

   function Valid (D : in out TDialog; Command : Natural) return Boolean is
   begin
      D.Error := Null_Unbounded_Wide_Wide_String;
      if Command not in cmOK | cmYes then
         return True;
      end if;
      for I in 1 .. D.ChildCount loop
         if D.Child (I).all in TInputLine'Class
           and then not TInputLine'Class (D.Child (I).all).IsValid
         then
            D.Error := To_Unbounded_Wide_Wide_String
              (TInputLine'Class (D.Child (I).all).Checker.ErrorMessage);
            D.SetCurrent (D.Child (I));
            return False;
         end if;
      end loop;
      for I in 1 .. D.ChildCount loop
         if D.Child (I).all in TInputLine'Class then
            declare
               Line : TInputLine renames TInputLine (D.Child (I).all);
            begin
               if Line.History > 0 and then not Line.Password then
                  AddHistory (Line.History, To_Wide_Wide_String (Line.Data));
               end if;
            end;
         end if;
      end loop;
      return True;
   end Valid;

   overriding procedure Draw (D : in out TDialog; P : TPainter) is
   begin
      TWindow (D).Draw (P);
      if Length (D.Error) > 0 then
         WriteStr (P, 2, D.Height - 1,
                   " " & To_Wide_Wide_String (D.Error) & " ", White, Red);
      end if;
   end Draw;

   procedure SetError (D : in out TDialog'Class; Message : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      D.Error := To_Unbounded_Wide_Wide_String (Message);
   end SetError;

   procedure AddHistory (Id : Positive; Text : Wide_Wide_String) is
      Hold  : Locking.Guard (Changes => False);
      Items : StringVectors.Vector;
      At_It : StringVectors.Extended_Index;
   begin
      if Text = "" then
         return;
      end if;
      if Histories.Contains (Id) then
         Items := Histories.Element (Id);
      end if;
      At_It := Items.Find_Index (Text);
      if At_It /= StringVectors.No_Index then
         Items.Delete (At_It);
      end if;
      Items.Prepend (Text);
      if Natural (Items.Length) > 20 then
         Items.Delete_Last;
      end if;
      Histories.Include (Id, Items);
   end AddHistory;

   --  Opens the list of a field, below it.
   procedure Open_History (Field : PInputLine) is
   begin
      if Field.History = 0 or else not Histories.Contains (Field.History) then
         return;
      end if;
      declare
         Items : constant StringVectors.Vector :=
           Histories.Element (Field.History);
         --  at least three rows, for the scroll bar
         Rows  : constant Positive :=
           Positive'Max (3, Positive'Min (6, Natural (Items.Length)));
         W     : constant Positive := Natural'Max (20, Field.Width + 2);
         H     : constant PDialog := new THistoryWindow;
         Win   : THistoryWindow renames THistoryWindow (H.all);
      begin
         H.SetBounds (Field.ScreenX - 1, Field.ScreenY, W, Rows + 2);
         H.SetFlags ((wfClose => True, others => False));
         Win.Field := Field;
         Win.List := NewListBox (1, 1, W - 2, Rows, Items);
         H.Insert (Win.List);
         RequestPopup (H);
      end;
   end Open_History;

   overriding procedure HandleEvent (D : in out THistoryWindow;
                                     E : in out TEvent) is
      --  a click on an item chooses it
      Chosen : constant Boolean :=
        (E.What = evKeyDown and then E.KeyCode = kbEnter)
        or else (E.What = evMouseDown and then E.Y in 1 .. D.Height - 2
                 and then E.X in 1 .. D.Width - 3);
   begin
      TDialog (D).HandleEvent (E);
      if Chosen then
         E := (What => evCommand, Command => cmOK, others => <>);
      end if;
   end HandleEvent;

   overriding function ClosesOutside (D : THistoryWindow) return Boolean is
      pragma Unreferenced (D);
   begin
      return True;
   end ClosesOutside;

   overriding function Closed (D : in out THistoryWindow; Command : Natural)
     return Natural is
   begin
      if Command = cmOK and then D.List.FocusedItem > 0 then
         D.Field.SetData (D.List.ItemText (D.List.FocusedItem));
      end if;
      return 0;
   end Closed;

   overriding procedure Draw (V : in out THistory; P : TPainter) is
   begin
      WriteStr (P, 0, 0, "▐", Green, LightGray);
      WriteStr (P, 1, 0, "▼", Black, Green);
      WriteStr (P, 2, 0, "▌", Green, LightGray);
   end Draw;

   overriding procedure HandleEvent (V : in out THistory; E : in out TEvent) is
   begin
      if E.What = evMouseDown then
         Open_History (V.Link);
         E.What := evNothing;
      end if;
   end HandleEvent;

   function NewHistory (X, Y : Integer; Link : PInputLine; Id : Positive)
     return PHistory is
   begin
      Link.History := Id;
      return V : constant PHistory := new THistory do
         V.Link := Link;
         V.SetBounds (X, Y, 3, 1);
      end return;
   end NewHistory;

   overriding procedure HandleEvent (D : in out TDialog; E : in out TEvent) is
   begin
      if E.What in evKeyDown | evMouseDown then
         D.Error := Null_Unbounded_Wide_Wide_String;
      end if;
      TWindow (D).HandleEvent (E);
      if E.What /= evKeyDown then
         return;
      end if;
      if E.KeyCode = kbEsc then
         E := (What => evCommand, Command => cmCancel, others => <>);
      elsif E.KeyCode = kbEnter then
         for I in 1 .. D.ChildCount loop
            declare
               F : constant PView := D.Child (I);
            begin
               if F.all in TButton'Class and then TButton (F.all).IsDefault
               then
                  E := (What => evCommand, Command => TButton (F.all).Command,
                        others => <>);
                  exit;
               end if;
            end;
         end loop;
      end if;
   end HandleEvent;

   function NewDialog (X, Y : Integer; Width, Height : Positive;
                       Title : Wide_Wide_String) return PDialog is
   begin
      return D : constant PDialog := new TDialog do
         D.SetBounds (X, Y, Width, Height);
         D.SetTitle (Title);
         --  as in Turbo Vision, a dialog moves and closes only
         D.SetFlags ((wfMove | wfClose => True, wfGrow | wfZoom => False));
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
      return V : constant PStaticText := new TStaticText'
        (TView with Text => To_Unbounded_Wide_Wide_String (Text))
      do
         V.SetBounds (X, Y, Text'Length, 1);
      end return;
   end NewStaticText;

   procedure SetText (V : in out TStaticText'Class; Text : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Text := To_Unbounded_Wide_Wide_String (Text);
      V.SetBounds (V.X, V.Y, Text'Length, V.Height);
   end SetText;

   function GetText (V : TStaticText'Class) return Wide_Wide_String is
      Hold : Locking.Guard (Changes => False);
   begin
      return To_Wide_Wide_String (V.Text);
   end GetText;

   --  TLabel ---------------------------------------------------------------

   overriding procedure Draw (V : in out TLabel; P : TPainter) is
   begin
      WriteCStr (P, 0, 0, To_Wide_Wide_String (V.Caption),
                 (if P.Focused then White else Black), Yellow, LightGray);
   end Draw;

   overriding procedure HandleEvent (V : in out TLabel; E : in out TEvent) is
   begin
      if E.What = evMouseDown then
         E.What := evNothing;
      elsif E.What = evKeyDown and then E.Alt
        and then IsHotKey (To_Wide_Wide_String (V.Caption), E.CharCode)
      then
         --  consumed; the group moves the focus to the linked control
         E := (What => evCommand, others => <>);
      end if;
   end HandleEvent;

   overriding function LinkedView (V : TLabel) return PView is (V.Link);

   function NewLabel (X, Y : Integer; Text : Wide_Wide_String;
                      Link : access TView'Class) return PLabel is
   begin
      return V : constant PLabel := new TLabel'
        (TView with Caption => To_Unbounded_Wide_Wide_String (Text),
         Link => PView (Link))
      do
         V.SetBounds (X, Y, CStrLen (Text), 1);
      end return;
   end NewLabel;

   --  TParamText -----------------------------------------------------------

   overriding procedure Draw (V : in out TParamText; P : TPainter) is
      T      : constant Wide_Wide_String := To_Wide_Wide_String (V.Text);
      Result : Unbounded_Wide_Wide_String;
      I      : Positive := T'First;
   begin
      while I <= T'Last loop
         if I + 2 <= T'Last and then T (I) = '{' and then T (I + 2) = '}'
           and then T (I + 1) in '1' .. '9'
         then
            Append (Result, V.Params (Wide_Wide_Character'Pos (T (I + 1))
                                      - Wide_Wide_Character'Pos ('0')));
            I := I + 3;
         else
            Append (Result, T (I));
            I := I + 1;
         end if;
      end loop;
      WriteStr (P, 0, 0, To_Wide_Wide_String (Result), Black, LightGray);
   end Draw;

   procedure SetParam (V : in out TParamText'Class; Index : Positive;
                       Value : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      if Index in V.Params'Range then
         V.Params (Index) := To_Unbounded_Wide_Wide_String (Value);
      end if;
   end SetParam;

   function NewParamText (X, Y : Integer; Width : Positive;
                          Text : Wide_Wide_String) return PParamText is
   begin
      return V : constant PParamText := new TParamText do
         V.Text := To_Unbounded_Wide_Wide_String (Text);
         V.SetBounds (X, Y, Width, 1);
      end return;
   end NewParamText;

   --  TButton --------------------------------------------------------------

   function ButtonWidth (Title : Wide_Wide_String) return Natural is
     (Natural'Max (10, CStrLen (Title) + 5));

   overriding procedure Draw (V : in out TButton; P : TPainter) is
      T     : constant Wide_Wide_String := To_Wide_Wide_String (V.Title);
      Fg    : constant TColor :=
        (if not CommandEnabled (V.Command) then DarkGray
         elsif P.Focused then White
         elsif V.IsDefault then LightCyan else Black);
      Shift : constant Natural := (if V.Pressed then 1 else 0);
      Wide  : constant Natural := V.Width - 1;
      Bg    : constant TColor := (if P.Focused then Blue else Green);
   begin
      FillRect (P, Shift, 0, Wide, 1, ' ', Fg, Bg);
      WriteCStr (P, Shift + (Wide - CStrLen (T)) / 2, 0, T, Fg,
                 (if CommandEnabled (V.Command) then Yellow else DarkGray), Bg);
      if P.Focused then
         --  marks that are visible even without colors
         WriteStr (P, Shift, 0, "►", Fg, Bg);
         WriteStr (P, Shift + Wide - 1, 0, "◄", Fg, Bg);
      end if;
      if not V.Pressed then
         WriteStr (P, Wide, 0, "▄", ShadowColor, LightGray);
         FillRect (P, 1, 1, Wide, 1, '▀', ShadowColor, LightGray);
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
   begin
      return CommandEnabled (V.Command);
   end Selectable;

   function NewButton (X, Y : Integer; Title : Wide_Wide_String;
                       Command : Natural; IsDefault : Boolean := False)
     return PButton is
   begin
      return V : constant PButton := new TButton'
        (TView with Title => To_Unbounded_Wide_Wide_String (Title),
         Command => Command, IsDefault => IsDefault, Pressed => False)
      do
         V.SetBounds (X, Y, ButtonWidth (Title), 2);
      end return;
   end NewButton;

   procedure SetTitle (V : in out TButton'Class; Title : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Title := To_Unbounded_Wide_Wide_String (Title);
      V.SetBounds (V.X, V.Y, ButtonWidth (Title), V.Height);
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
            WriteStr (P, Col, 0, (1 => C), White, Blue);
            if P.Focused and then I = V.CurPos then
               PlaceCursor (P, Col, 0);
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
               declare
                  Text : Unbounded_Wide_Wide_String := V.Data;
               begin
                  Insert (Text, V.CurPos + 1, (1 => E.CharCode));
                  if V.Checker = null then
                     V.Data := Text;
                     V.CurPos := V.CurPos + 1;
                  elsif V.CurPos < N then
                     if V.Checker.IsValidInput (To_Wide_Wide_String (Text))
                     then
                        V.Data := Text;
                        V.CurPos := V.CurPos + 1;
                     end if;
                  else
                     --  at the end a picture adds its own characters
                     declare
                        Full : constant Wide_Wide_String :=
                          V.Checker.all.Fill (To_Wide_Wide_String (Text));
                     begin
                        if Full'Length <= V.MaxLen
                          and then V.Checker.IsValidInput (Full)
                        then
                           V.Data := To_Unbounded_Wide_Wide_String (Full);
                           V.CurPos := Full'Length;
                        end if;
                     end;
                  end if;
               end;
            end if;
         when kbDown =>
            if V.History = 0 then
               return;
            end if;
            Open_History (V'Unchecked_Access);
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
      return V : constant PInputLine := new TInputLine'
        (TView with Data => Null_Unbounded_Wide_Wide_String,
         CurPos => 0, FirstPos => 0, MaxLen => MaxLen, Password => Password,
         Checker => null, History => 0)
      do
         V.SetBounds (X, Y, Width, 1);
      end return;
   end NewInputLine;

   procedure SetValidator (V : in out TInputLine'Class;
                           Validator : PValidator) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Checker := Validator;
   end SetValidator;

   function IsValid (V : TInputLine'Class) return Boolean is
      Hold : Locking.Guard (Changes => False);
   begin
      return V.Checker = null
        or else V.Checker.IsValid (To_Wide_Wide_String (V.Data));
   end IsValid;

   overriding procedure Done (V : in out TInputLine) is
      procedure Free is new Ada.Unchecked_Deallocation
        (TValidator'Class, PValidator);
   begin
      Free (V.Checker);
   end Done;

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
      return (V.Bits / 2 ** (Item - 1)) mod 2 = 1;
   end Mark;

   overriding procedure Press (V : in out TCheckBoxes; Item : Positive) is
      Hold : Locking.Guard (Changes => True);
   begin
      if V.Mark (Item) then
         V.Bits := V.Bits - 2 ** (Item - 1);
      else
         V.Bits := V.Bits + 2 ** (Item - 1);
      end if;
   end Press;

   overriding function Box (V : TCheckBoxes; Item : Positive)
     return Wide_Wide_String is
     (if V.Mark (Item) then "[X]" else "[ ]");

   overriding function Mark (V : TRadioButtons; Item : Positive)
     return Boolean is
      Hold : Locking.Guard (Changes => False);
   begin
      return V.Bits = Item;
   end Mark;

   overriding procedure Press (V : in out TRadioButtons; Item : Positive) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Bits := Item;
   end Press;

   overriding function Box (V : TRadioButtons; Item : Positive)
     return Wide_Wide_String is
     (if V.Mark (Item) then "(•)" else "( )");

   function NewCheckBoxes (X, Y : Integer; Width : Positive;
                           Strings : StringVectors.Vector) return PCheckBoxes is
   begin
      return V : constant PCheckBoxes := new TCheckBoxes'
        (TView with Strings => Strings, Sel => 1, Bits => 0)
      do
         V.SetBounds (X, Y, Width, Natural (Strings.Length));
      end return;
   end NewCheckBoxes;

   function NewRadioButtons (X, Y : Integer; Width : Positive;
                             Strings : StringVectors.Vector)
     return PRadioButtons is
   begin
      return V : constant PRadioButtons := new TRadioButtons'
        (TView with Strings => Strings, Sel => 1, Bits => 1)
      do
         V.SetBounds (X, Y, Width, Natural (Strings.Length));
      end return;
   end NewRadioButtons;

   function Selected (V : TRadioButtons'Class) return Positive is
      Hold : Locking.Guard (Changes => False);
   begin
      return V.Bits;
   end Selected;

   function Value (V : TCluster'Class) return Natural is
      Hold : Locking.Guard (Changes => False);
   begin
      return V.Bits;
   end Value;

   procedure SetValue (V : in out TCluster'Class; Value : Natural) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Bits := Value;
   end SetValue;

   procedure SetMark (V : in out TCluster'Class; Item : Positive;
                      Value : Boolean) is
      Hold : Locking.Guard (Changes => True);
   begin
      if Item > Natural (V.Strings.Length) or else V.Mark (Item) = Value then
         return;
      end if;
      if V in TMultiCheckBoxes'Class then
         TMultiCheckBoxes (V).Current (Item) := (if Value then 1 else 0);
         return;
      end if;
      --  only check boxes can be unmarked
      if Value or else V in TCheckBoxes'Class then
         V.Press (Item);
      end if;
   end SetMark;

   --  TMultiCheckBoxes -----------------------------------------------------

   overriding function Mark (V : TMultiCheckBoxes; Item : Positive)
     return Boolean is
   begin
      return V.State (Item) > 0;
   end Mark;

   overriding procedure Press (V : in out TMultiCheckBoxes; Item : Positive) is
      Hold : Locking.Guard (Changes => True);
   begin
      if Item <= V.Current'Last then
         V.Current (Item) := (V.Current (Item) + 1) mod Length (V.Marks_Of);
      end if;
   end Press;

   overriding function Box (V : TMultiCheckBoxes; Item : Positive)
     return Wide_Wide_String is
     ('[' & Element (V.Marks_Of, V.State (Item) + 1) & ']');

   function State (V : TMultiCheckBoxes'Class; Item : Positive) return Natural
   is
      Hold : Locking.Guard (Changes => False);
   begin
      return (if Item <= V.Current'Last then V.Current (Item) else 0);
   end State;

   procedure SetState (V : in out TMultiCheckBoxes'Class; Item : Positive;
                       State : Natural) is
      Hold : Locking.Guard (Changes => True);
   begin
      if Item <= V.Current'Last and then State < Length (V.Marks_Of) then
         V.Current (Item) := State;
      end if;
   end SetState;

   function NewMultiCheckBoxes (X, Y : Integer; Width : Positive;
                                Strings : StringVectors.Vector;
                                States : Wide_Wide_String)
     return PMultiCheckBoxes is
   begin
      return V : constant PMultiCheckBoxes := new TMultiCheckBoxes do
         V.Strings := Strings;
         V.Marks_Of := To_Unbounded_Wide_Wide_String (States);
         V.SetBounds (X, Y, Width, Natural (Strings.Length));
      end return;
   end NewMultiCheckBoxes;

   --  TSortedListBox -------------------------------------------------------

   overriding procedure HandleEvent (V : in out TSortedListBox;
                                     E : in out TEvent) is
   begin
      if E.What = evKeyDown and then not E.Alt and then E.KeyCode = kbChar
      then
         declare
            Wanted : constant Wide_Wide_String :=
              To_Lower (To_Wide_Wide_String (V.Typed) & E.CharCode);
         begin
            for I in 1 .. Natural (V.List.Length) loop
               declare
                  Item : constant Wide_Wide_String :=
                    To_Lower (V.List.Element (I));
               begin
                  if Item'Length >= Wanted'Length
                    and then Item (Item'First .. Item'First + Wanted'Length - 1)
                             = Wanted
                  then
                     Append (V.Typed, E.CharCode);
                     V.FocusItem (I);
                     exit;
                  end if;
               end;
            end loop;
         end;
         E.What := evNothing;
         return;
      end if;
      if E.What in evKeyDown | evMouseDown then
         V.Typed := Null_Unbounded_Wide_Wide_String;
      end if;
      TListBox (V).HandleEvent (E);
   end HandleEvent;

   function NewSortedListBox (X, Y : Integer; Width, Height : Positive;
                              List : StringVectors.Vector)
     return PSortedListBox is
   begin
      return V : constant PSortedListBox := new TSortedListBox do
         V.SetBounds (X, Y, Width, Height);
         V.NewList (List);
      end return;
   end NewSortedListBox;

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
               --  green only with the focus, so it shows where Tab is; without
               --  it only the text changes, not to look like a hole in the list
               if P.Focused then
                  Fg := White;
                  Bg := Green;
                  FillRect (P, 0, Row, V.Width - 1, 1, ' ', Fg, Bg);
               else
                  Fg := Yellow;
               end if;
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
      V.SetSelected (Item, not V.IsSelected (Item));
   end Toggle;

   overriding procedure HandleEvent (V : in out TListBox; E : in out TEvent) is
   begin
      if E.What in evMouseMove | evMouseUp and then V.Dragging then
         V.FocusItem (ScrollBarTarget
                           (Integer'Max (1, Integer'Min (E.Y, V.Height - 2)),
                            V.Height, V.Item, Natural (V.List.Length)));
         V.Dragging := E.What /= evMouseUp;
      elsif E.What = evMouseWheel then
         WheelScroll (E.Wheel, V.Height, Natural (V.List.Length),
                      V.Item, V.TopItem);
      elsif E.What = evMouseDown then
         if E.X = V.Width - 1 then
            --  the arrows move one item; the rest of the bar jumps and drags
            V.FocusItem (ScrollBarTarget
                              (E.Y, V.Height, V.Item, Natural (V.List.Length)));
            V.Dragging := E.Y in 1 .. V.Height - 2;
         elsif V.TopItem + E.Y <= Natural (V.List.Length) then
            V.FocusItem (V.TopItem + E.Y);
            if V.Multiple then
               Toggle (V, V.Item);
            end if;
         end if;
      elsif E.What = evKeyDown and then not E.Alt then
         case E.KeyCode is
            when kbUp   => V.FocusItem (V.Item - 1);
            when kbDown => V.FocusItem (V.Item + 1);
            when kbPgUp => V.FocusItem (V.Item - V.Height);
            when kbPgDn => V.FocusItem (V.Item + V.Height);
            when kbHome => V.FocusItem (1);
            when kbEnd  => V.FocusItem (Natural (V.List.Length));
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
      return V : constant PListBox := new TListBox'
        (TView with List => List, Item => 1, TopItem => 1,
         Multiple => Multiple, Marks => ItemSets.Empty_Set, Dragging => False)
      do
         V.SetBounds (X, Y, Width, Height);
      end return;
   end NewListBox;

   procedure NewList (V : in out TListBox'Class; List : StringVectors.Vector) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.List := List;
      if V in TSortedListBox'Class then
         Sorting.Sort (V.List);
      end if;
      V.Item := 1;
      V.TopItem := 1;
      V.Marks.Clear;
   end NewList;

   procedure AddItem (V : in out TListBox'Class; Item : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.List.Append (Item);
      if V in TSortedListBox'Class then
         Sorting.Sort (V.List);
      end if;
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
