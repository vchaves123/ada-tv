--  Uses the control of counter_view: Tab moves, + and - change the number.
with App;          use App;
with Counter_View; use Counter_View;
with Dialogs;      use Dialogs;
with Views;        use Views;

procedure Counter is
   Application : TApplication;
   Window : constant PWindow := NewWindow (20, 5, 40, 8, "Counter");

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is null;
begin
   Window.Insert (NewStaticText (3, 2, "First:"));
   Window.Insert (NewCounter (12, 2));
   Window.Insert (NewStaticText (3, 4, "Second:"));
   declare
      Second : constant PCounter := NewCounter (12, 4);
   begin
      Second.SetValue (10);
      Window.Insert (Second);
   end;
   Application.Insert (Window);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Counter;
