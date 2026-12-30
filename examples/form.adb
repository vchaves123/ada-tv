--  Labels, validators and the history of a field.  F2 opens the form.
with App;        use App;
with Dialogs;    use Dialogs;
with Drivers;    use Drivers;
with Validators; use Validators;
with Views;      use Views;

procedure Form is
   cmForm : constant := cmUser;

   Application : TApplication;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
      D    : PDialog;
      Name : PInputLine;
      Port : PInputLine;
      Date : PInputLine;
   begin
      if Command /= cmForm then
         return;
      end if;
      D := NewDialog (14, 4, 52, 13, "Server");
      Name := NewInputLine (14, 2, 30);
      Port := NewInputLine (14, 4, 8, MaxLen => 5);
      Date := NewInputLine (14, 6, 14, MaxLen => 10);
      Port.SetValidator (NewRangeValidator (1, 65535));
      Date.SetValidator (NewPXPictureValidator ("##/##/####"));

      D.Insert (Name);
      D.Insert (NewHistory (45, 2, Name, Id => 1));
      D.Insert (NewLabel (3, 2, "~N~ame:", Name));
      D.Insert (Port);
      D.Insert (NewLabel (3, 4, "~P~ort:", Port));
      D.Insert (Date);
      D.Insert (NewLabel (3, 6, "~D~ate:", Date));
      D.Insert (NewButton (12, 9, "~O~K", cmOK, IsDefault => True));
      D.Insert (NewButton (28, 9, "~C~ancel", cmCancel));

      declare
         Answer : constant Natural := Application.ExecView (D);
         pragma Unreferenced (Answer);
      begin
         Dispose (D);
      end;
   end HandleCommand;

begin
   Application.StatusLine.NewStatusKey ("~F2~ Form", cmForm, KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Form;
