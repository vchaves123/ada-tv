--  TWindow and TStaticText: the smallest program.  Alt-X exits.
with App;     use App;
with Dialogs; use Dialogs;
with Views;   use Views;

procedure Hello is
   Application : TApplication;
   Window      : constant PWindow := NewWindow (20, 5, 40, 7, "Hello");

   --  no commands of our own yet
   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is null;
begin
   Insert (Window.all, NewStaticText (13, 3, "Hello, world!"));
   Insert (Application, Window);

   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Hello;
