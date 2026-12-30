--  A small text editor: edit windows, the file dialog, a popup menu on the
--  right button and F1 help.
--
--     ./bin/examples/editor
with App;          use App;
with Dialogs;      use Dialogs;
with Drivers;      use Drivers;
with Editors;      use Editors;
with File_Dialogs; use File_Dialogs;
with Help;
with Popups;       use Popups;
with Views;        use Views;

procedure Editor is
   cmOpen : constant := cmUser;

   Application : TApplication;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
   begin
      case Command is
         when cmOpen =>
            declare
               D : PDialog := PDialog
                 (NewFileDialog ("Open", Must_Exist => False));
            begin
               if Application.ExecView (D) = cmOK then
                  Application.Insert
                    (NewEditWindow (2, 1, 74, 20, PFileDialog (D).FileName));
               end if;
               Dispose (D);
            end;
         when cmContext =>
            declare
               Menu : constant PMenuPopup := NewMenuPopup;
            begin
               Menu.NewItem ("~O~pen...", cmOpen);
               Menu.NewItem ("~T~ile", cmTile);
               Menu.NewItem ("C~a~scade", cmCascade);
               Menu.NewItem ("~C~lose", cmClose);
               Application.Popup
                 (Menu, Application.ContextX, Application.ContextY);
            end;
         when others => null;
      end case;
   end HandleCommand;

begin
   Help.Register
     (1, "Editor",
      "Ctrl+S saves, Ctrl+Z undoes." & Wide_Wide_Character'Val (10)
      & "Ctrl+B starts and ends a selection." & Wide_Wide_Character'Val (10)
      & "Ctrl+C copies, Ctrl+X cuts and Ctrl+V pastes.");
   Application.StatusLine.NewStatusKey ("~F1~ Help", cmHelp, KeyCode => kbF1);
   Application.StatusLine.NewStatusKey ("~F3~ Open", cmOpen, KeyCode => kbF3);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Editor;
