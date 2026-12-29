--  TButton: each button sends a command to the program.
with App;     use App;
with Dialogs; use Dialogs;
with Views;   use Views;

procedure Buttons is
   cmHello : constant := cmUser;

   Application : TApplication;
   Window      : constant PWindow := NewWindow (20, 5, 40, 8, "Buttons");

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
   begin
      if Command = cmHello then
         declare
            Box : constant PWindow := NewWindow (25, 14, 30, 5, "Message");
         begin
            Insert (Box.all, NewStaticText (3, 2, "You pressed Hello."));
            Insert (Application, Box);
         end;
      end if;
   end HandleCommand;
begin
   Insert (Window.all, NewButton (6, 3, "~H~ello", cmHello));
   Insert (Window.all, NewButton (22, 3, "E~x~it", cmQuit));
   Insert (Application, Window);

   Application.Run (HandleCommand'Access);
end Buttons;
