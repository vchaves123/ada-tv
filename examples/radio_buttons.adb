--  TRadioButtons: F2 chooses exactly one option.
with App;     use App;
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Views;   use Views;

procedure Radio_Buttons is
   cmChoose : constant := cmUser;

   Application : TApplication;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
      D      : PDialog := NewDialog (20, 4, 40, 11, "Radio buttons");
      Labels : StringVectors.Vector;
   begin
      if Command = cmChoose then
         Labels.Append ("~D~HCP");
         Labels.Append ("~S~tatic");
         declare
            Radios : constant PRadioButtons :=
              NewRadioButtons (3, 2, 30, Labels);
         begin
            D.Insert (Radios);
            D.Insert (NewButton (8, 7, "~O~K", cmOK, IsDefault => True));
            D.Insert (NewButton (22, 7, "~C~ancel", cmCancel));

            if Application.ExecView (D) = cmOK then
               declare
                  W : constant PWindow := NewWindow (20, 6, 40, 6, "Result");
               begin
                  W.Insert (NewStaticText
                              (3, 2, "Chosen: " &
                                 (if Radios.Selected = 1 then "DHCP"
                                  else "static")));
                  Application.Insert (W);
               end;
            end if;
         end;
      end if;
      Dispose (D);
   end HandleCommand;
begin
   Application.StatusLine.NewStatusKey ("~F2~ Choose", cmChoose,
                                        KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Radio_Buttons;
