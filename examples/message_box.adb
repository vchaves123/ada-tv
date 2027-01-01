--  Ready made dialogs: InputBox asks, MessageBox tells and confirms.
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with App;     use App;
with Drivers; use Drivers;
with Msg_Box; use Msg_Box;
with Views;   use Views;

procedure Message_Box is
   cmAsk : constant := cmUser;

   Application : TApplication;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
      Name   : Unbounded_Wide_Wide_String :=
        To_Unbounded_Wide_Wide_String ("world");
      Answer : Natural;
   begin
      if Command /= cmAsk then
         return;
      end if;
      if InputBox (Application, "Name", "Your name:", Name) /= cmOK then
         return;
      end if;
      Answer := MessageBox
        (Application, "Greet " & To_Wide_Wide_String (Name) & "?",
         mfConfirmation or mfYesNoCancel);
      if Answer = cmYes then
         Answer := MessageBox
           (Application, "Hello, " & To_Wide_Wide_String (Name) & "!",
            mfInformation or mfOKButton);
      end if;
   end HandleCommand;

begin
   Application.StatusLine.NewStatusKey ("~F2~ Ask", cmAsk, KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Message_Box;
