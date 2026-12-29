--  TListBox: a single choice list and a multiple selection list.
with App;     use App;
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Views;   use Views;

procedure List_Box is
   cmChoose : constant := cmUser;

   Application : TApplication;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
      D     : PDialog := NewDialog (10, 3, 60, 14, "List boxes");
      Items : StringVectors.Vector;
   begin
      if Command = cmChoose then
         Items.Append ("NetBSD");
         Items.Append ("FreeBSD");
         Items.Append ("OpenBSD");
         Items.Append ("Linux");
         Items.Append ("illumos");
         Items.Append ("Other");
         declare
            One  : constant PListBox := NewListBox (3, 3, 24, 4, Items);
            Many : constant PListBox :=
              NewListBox (32, 3, 24, 4, Items, Multiple => True);
         begin
            Insert (D.all, NewStaticText (3, 2, "One"));
            Insert (D.all, One);
            Insert (D.all, NewStaticText (32, 2, "Many (Space marks)"));
            Insert (D.all, Many);
            Insert (D.all, NewButton (16, 10, "~O~K", cmOK, IsDefault => True));
            Insert (D.all, NewButton (32, 10, "~C~ancel", cmCancel));

            if ExecView (Application, D) = cmOK then
               declare
                  W     : constant PWindow :=
                    NewWindow (20, 5, 40, 12, "Result");
                  Row   : Positive := 3;
               begin
                  Insert (W.all, NewStaticText
                            (3, 2, "One: " & Items (One.Item)));
                  for I in 1 .. Natural (Items.Length) loop
                     if Many.IsSelected (I) then
                        Insert (W.all, NewStaticText
                                  (3, Row, "Many: " & Items (I)));
                        Row := Row + 1;
                     end if;
                  end loop;
                  Insert (Application, W);
               end;
            end if;
         end;
      end if;
      Dispose (D);
   end HandleCommand;
begin
   Application.StatusLine.NewStatusKey ("~F2~ Choose", cmChoose,
                                        KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end List_Box;
