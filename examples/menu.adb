--  TMenuBar and TStatusLine: menus, submenus, separators, shortcuts and your
--  own commands.
with App;     use App;
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Views;   use Views;

procedure Menu is
   cmNew   : constant := cmUser;
   cmAbout : constant := cmUser + 1;
   cmNotes : constant := cmUser + 2;
   cmTasks : constant := cmUser + 3;

   Application : TApplication;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
      W : constant PWindow := NewWindow (20, 6, 40, 6, "Command");
   begin
      W.Insert (NewStaticText
                  (3, 2, (case Command is
                             when cmNew   => "You chose New.",
                             when cmAbout => "You chose About.",
                             when cmNotes => "You chose Notes.txt.",
                             when cmTasks => "You chose Tasks.txt.",
                             when others  => "Unknown command.")));
      Application.Insert (W);
   end HandleCommand;
begin
   Application.MenuBar.NewSubMenu ("~F~ile");
   Application.MenuBar.NewItem ("~N~ew          F2", cmNew);
   Application.MenuBar.BeginSubMenu ("~R~ecent");
   Application.MenuBar.NewItem ("~N~otes.txt", cmNotes);
   Application.MenuBar.NewItem ("~T~asks.txt", cmTasks);
   Application.MenuBar.EndSubMenu;
   Application.MenuBar.NewSeparator;
   Application.MenuBar.NewItem ("E~x~it      Alt-X", cmQuit);
   Application.MenuBar.NewSubMenu ("~H~elp");
   Application.MenuBar.NewItem ("~A~bout", cmAbout);

   Application.StatusLine.NewStatusKey ("~F2~ New", cmNew, KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~F10~ Menu", 0);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Menu;
