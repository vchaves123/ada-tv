with Ada.Containers.Indefinite_Vectors;
with Dialogs; use Dialogs;
with Views;   use Views;

package body Msg_Box is

   package LineVectors is new Ada.Containers.Indefinite_Vectors
     (Positive, Wide_Wide_String);

   NewLine : constant Wide_Wide_Character := Wide_Wide_Character'Val (10);

   --  Msg in lines of at most Width characters, broken at spaces when possible.
   function Wrap (Msg : Wide_Wide_String; Width : Positive)
     return LineVectors.Vector
   is
      Lines : LineVectors.Vector;
      First : Positive := Msg'First;
   begin
      while First <= Msg'Last loop
         declare
            Stop  : Natural := First;       --  after the last one that fits
            Space : Natural := 0;           --  last space seen
         begin
            while Stop <= Msg'Last and then Msg (Stop) /= NewLine
              and then Stop - First < Width
            loop
               if Msg (Stop) = ' ' then
                  Space := Stop;
               end if;
               Stop := Stop + 1;
            end loop;
            if Stop > Msg'Last then
               Lines.Append (Msg (First .. Msg'Last));
               First := Stop;
            elsif Msg (Stop) = NewLine or Msg (Stop) = ' ' then
               Lines.Append (Msg (First .. Stop - 1));
               First := Stop + 1;
            elsif Space > First then
               Lines.Append (Msg (First .. Space - 1));
               First := Space + 1;
            else
               --  a word longer than the box is cut
               Lines.Append (Msg (First .. Stop - 1));
               First := Stop;
            end if;
         end;
      end loop;
      return Lines;
   end Wrap;

   --  A dialog of that size, or as much of it as fits, in the middle.
   function Centered (Application : in out TApplication'Class;
                      Width, Height : Positive;
                      Title : Wide_Wide_String) return PDialog
   is
      W : constant Positive :=
        Positive'Min (Width, Positive'Max (1, Application.DeskTop.Width));
      H : constant Positive :=
        Positive'Min (Height, Positive'Max (1, Application.DeskTop.Height));
   begin
      return NewDialog ((Application.DeskTop.Width - W) / 2,
                        (Application.DeskTop.Height - H) / 2, W, H, Title);
   end Centered;

   function MessageBox (Application : in out TApplication'Class;
                        Msg         : Wide_Wide_String;
                        Options     : TMessageOptions := mfOKButton)
                        return Natural
   is
      Title : constant Wide_Wide_String :=
        (if Options (mbError) then "Error"
         elsif Options (mbWarning) then "Warning"
         elsif Options (mbConfirmation) then "Confirm"
         else "Information");

      Longest_Allowed : constant Positive :=
        Positive'Max (20, Application.DeskTop.Width - 12);
      Lines : constant LineVectors.Vector := Wrap (Msg, Longest_Allowed);

      Buttons : array (1 .. 4) of PButton;
      Count   : Natural := 0;
      Total   : Natural := 0;        --  width of the buttons and their gaps
      Width   : Natural := Title'Length + 14;
      D       : PDialog;
      Result  : Natural;

      procedure Add (Label : Wide_Wide_String; Command : Natural) is
      begin
         Count := Count + 1;
         Buttons (Count) := NewButton (0, 0, Label, Command,
                                       IsDefault => Count = 1);
         Total := Total + Buttons (Count).Width + (if Count > 1 then 2 else 0);
      end Add;
   begin
      if Options (mbYesButton) then
         Add ("~Y~es", cmYes);
      end if;
      if Options (mbNoButton) then
         Add ("~N~o", cmNo);
      end if;
      if Options (mbOKButton) then
         Add ("O~K~", cmOK);
      end if;
      if Options (mbCancelButton) then
         Add ("~C~ancel", cmCancel);
      end if;
      if Count = 0 then
         Add ("O~K~", cmOK);
      end if;

      for Line of Lines loop
         Width := Natural'Max (Width, Line'Length + 6);
      end loop;
      Width := Natural'Max (Width, Total + 6);

      D := Centered (Application, Width,
                     Natural (Lines.Length) + 6, Title);
      for I in 1 .. Natural (Lines.Length) loop
         --  the last rows of the dialog belong to the buttons
         exit when I + 1 > D.Height - 5;
         D.Insert (NewStaticText (3, I + 1, Lines (I)));
      end loop;
      declare
         X : Integer := (D.Width - Total) / 2;
      begin
         for I in 1 .. Count loop
            Buttons (I).MoveTo (X, D.Height - 3);
            X := X + Buttons (I).Width + 2;
            D.Insert (Buttons (I));
         end loop;
      end;

      Result := Application.ExecView (D);
      Dispose (D);
      return (if Result = cmClose then cmCancel else Result);
   end MessageBox;

   function InputBox (Application : in out TApplication'Class;
                      Title       : Wide_Wide_String;
                      Field       : Wide_Wide_String;
                      Value       : in out Unbounded_Wide_Wide_String;
                      Limit       : Positive := 255) return Natural
   is
      Width : constant Positive :=
        Positive'Max (Positive'Max (40, Positive'Min (Limit, 60) + 6),
                      Positive'Max (Title'Length + 14, Field'Length + 6));
      D      : PDialog := Centered (Application, Width, 8, Title);
      Line   : constant PInputLine :=
        NewInputLine (3, 3, Positive'Max (1, D.Width - 6), MaxLen => Limit);
      Result : Natural;
   begin
      Line.SetData (To_Wide_Wide_String (Value));
      D.Insert (NewStaticText (3, 2, Field));
      D.Insert (Line);
      D.Insert (NewButton (D.Width / 2 - 11, 5, "O~K~", cmOK,
                                  IsDefault => True));
      D.Insert (NewButton (D.Width / 2 + 1, 5, "~C~ancel", cmCancel));

      Result := Application.ExecView (D);
      if Result = cmOK then
         Value := To_Unbounded_Wide_Wide_String (Line.GetData);
      end if;
      Dispose (D);
      return (if Result = cmOK then cmOK else cmCancel);
   end InputBox;

end Msg_Box;
