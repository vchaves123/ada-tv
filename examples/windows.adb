--  Several windows: numbers (Alt+1 to Alt+9), tile, cascade, and a command
--  that is disabled while it makes no sense.
with App;     use App;
with Drivers; use Drivers;
with Views;   use Views;

procedure Windows is
   cmNew : constant := cmUser;
   Limit : constant := 4;

   Application : TApplication;
   Count       : Natural := 0;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
   begin
      if Command = cmNew and then Count < Limit then
         Count := Count + 1;
         Application.Insert
           (NewWindow (2 * Count, Count, 40, 10, "Window"));
         if Count = Limit then
            DisableCommand (cmNew);   --  menu and status line dim it
         end if;
      end if;
   end HandleCommand;

begin
   Application.MenuBar.NewSubMenu ("~W~indow");
   Application.MenuBar.NewItem ("~N~ew       F2", cmNew);
   Application.MenuBar.NewItem ("~T~ile", cmTile);
   Application.MenuBar.NewItem ("C~a~scade", cmCascade);
   Application.MenuBar.NewItem ("~Z~oom      F5", cmZoom);
   Application.StatusLine.NewStatusKey ("~F2~ New", cmNew, KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Windows;
