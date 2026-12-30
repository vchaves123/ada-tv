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
            Box.Insert (NewStaticText (3, 2, "You pressed Hello."));
            Application.Insert (Box);
         end;
      end if;
   end HandleCommand;
begin
   Window.Insert (NewButton (6, 3, "~H~ello", cmHello));
   Window.Insert (NewButton (22, 3, "E~x~it", cmQuit));
   Application.Insert (Window);

   Application.Run (HandleCommand'Access);
end Buttons;
