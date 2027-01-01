--  A splash screen: nothing on the screen but the welcome box, then the menu
--  bar and the status line come back.
with App;        use App;
with Dialogs;    use Dialogs;
with Drivers;    use Drivers;
with Splash_Box; use Splash_Box;
with Views;      use Views;

procedure Splash is
   cmSplash : constant := cmUser;

   Application : TApplication;

   --  Shows or hides everything around the desktop.
   procedure Surroundings (Application : in out TApplication'Class;
                           Shown       : Boolean) is
      Rows : constant Natural := (if Shown then 1 else 0);
   begin
      Application.ShowMenuBar (Shown);
      Application.ShowStatusLine (Shown);
      Application.SetDeskTopRows (Rows, Rows);
   end Surroundings;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
   begin
      if Command /= cmSplash then
         return;
      end if;
      Surroundings (Application, False);
      declare
         D : PDialog := NewSplash
           ((Application.DeskTop.Width - Box_Width) / 2,
            (Application.DeskTop.Height - Box_Height) / 2);
         Answer : constant Natural := Application.ExecView (D);
         pragma Unreferenced (Answer);
      begin
         Dispose (D);
      end;
      Surroundings (Application, True);
   end HandleCommand;

begin
   Application.MenuBar.NewSubMenu ("~F~ile");
   Application.MenuBar.NewItem ("E~x~it", cmQuit);
   Application.StatusLine.NewStatusKey ("~F2~ Splash", cmSplash,
                                        KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Surroundings (Application, False);
   Application.PostCommand (cmSplash);   --  delivered when Run starts
   Application.Run (HandleCommand'Access);
end Splash;
