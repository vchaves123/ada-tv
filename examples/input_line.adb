--  TInputLine: F2 asks for a name in a dialog.
with App;     use App;
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Views;   use Views;

procedure Input_Line is
   cmAsk : constant := cmUser;

   Application : TApplication;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
      D    : PDialog := NewDialog (18, 5, 44, 10, "Input");
      Name : constant PInputLine := NewInputLine (10, 2, 28, MaxLen => 40);
   begin
      if Command = cmAsk then
         Name.SetData ("world");
         D.Insert (NewStaticText (3, 2, "Name:"));
         D.Insert (Name);
         D.Insert (NewButton (10, 6, "~O~K", cmOK, IsDefault => True));
         D.Insert (NewButton (24, 6, "~C~ancel", cmCancel));

         if Application.ExecView (D) = cmOK then
            declare
               W : constant PWindow := NewWindow (20, 6, 40, 6, "Result");
            begin
               --  read the controls before disposing the dialog
               W.Insert (NewStaticText
                           (3, 2, "Hello, " & Name.GetData & "!"));
               Application.Insert (W);
            end;
         end if;
      end if;
      Dispose (D);
   end HandleCommand;
begin
   Application.StatusLine.NewStatusKey ("~F2~ Ask", cmAsk, KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Input_Line;
