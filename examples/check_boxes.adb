--  TCheckBoxes: F2 chooses independent options.  Space marks.
with App;     use App;
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Views;   use Views;

procedure Check_Boxes is
   cmChoose : constant := cmUser;

   Application : TApplication;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
      D      : PDialog := NewDialog (20, 4, 40, 11, "Check boxes");
      Labels : StringVectors.Vector;
   begin
      if Command = cmChoose then
         Labels.Append ("~S~SH");
         Labels.Append ("~N~TP");
         declare
            Boxes : constant PCheckBoxes := NewCheckBoxes (3, 2, 30, Labels);
         begin
            D.Insert (Boxes);
            D.Insert (NewButton (8, 7, "~O~K", cmOK, IsDefault => True));
            D.Insert (NewButton (22, 7, "~C~ancel", cmCancel));

            if Application.ExecView (D) = cmOK then
               declare
                  W : constant PWindow := NewWindow (20, 6, 40, 7, "Result");
               begin
                  W.Insert (NewStaticText
                              (3, 2, "SSH: " &
                                 (if Boxes.Mark (1) then "yes" else "no")));
                  W.Insert (NewStaticText
                              (3, 3, "NTP: " &
                                 (if Boxes.Mark (2) then "yes" else "no")));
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
end Check_Boxes;
