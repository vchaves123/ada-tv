--  The color dialog (F2) and a theme set by the program (F3).
with App;           use App;
with Color_Dialogs; use Color_Dialogs;
with Dialogs;       use Dialogs;
with Drivers;       use Drivers;
with Views;         use Views;

procedure Colors is
   cmColors : constant := cmUser;
   cmDark   : constant := cmUser + 1;

   Application : TApplication;
   Window : constant PWindow := NewWindow (6, 3, 50, 9, "Colors");

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
   begin
      case Command is
         when cmColors =>
            declare
               D      : PDialog := PDialog (NewColorDialog);
               Answer : constant Natural := Application.ExecView (D);
               pragma Unreferenced (Answer);
            begin
               Dispose (D);
            end;
         when cmDark =>
            SetPalette (MakePalette (thDark));
         when others => null;
      end case;
   end HandleCommand;

begin
   Window.Insert (NewStaticText (3, 3, "F2 chooses the colors, F3 goes dark."));
   Application.Insert (Window);
   Application.StatusLine.NewStatusKey ("~F2~ Colors", cmColors,
                                        KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~F3~ Dark", cmDark, KeyCode => kbF3);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Colors;
