--  The file dialog (F2) and the directory dialog (F3).
with App;          use App;
with Dialogs;      use Dialogs;
with Drivers;      use Drivers;
with File_Dialogs; use File_Dialogs;
with Msg_Box;      use Msg_Box;
with Views;        use Views;

procedure Files is
   cmOpen  : constant := cmUser;
   cmChDir : constant := cmUser + 1;

   Application : TApplication;

   procedure Tell (Application : in out TApplication'Class;
                   Text        : Wide_Wide_String) is
      Answer : constant Natural := MessageBox (Application, Text);
      pragma Unreferenced (Answer);
   begin
      null;
   end Tell;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
      D : PDialog;
   begin
      case Command is
         when cmOpen =>
            D := PDialog (NewFileDialog ("Open a file"));
            if Application.ExecView (D) = cmOK then
               Tell (Application, PFileDialog (D).FileName);
            end if;
            Dispose (D);
         when cmChDir =>
            D := PDialog (NewChDirDialog ("Choose a directory"));
            if Application.ExecView (D) = cmOK then
               Tell (Application, PFileDialog (D).Directory);
            end if;
            Dispose (D);
         when others => null;
      end case;
   end HandleCommand;

begin
   Application.StatusLine.NewStatusKey ("~F2~ File", cmOpen, KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~F3~ Directory", cmChDir,
                                        KeyCode => kbF3);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Files;
