--  A text field with several lines.  F2 opens the dialog.
with App;       use App;
with Dialogs;   use Dialogs;
with Drivers;   use Drivers;
with Editors;   use Editors;
with Msg_Box;   use Msg_Box;
with Scrollers; use Scrollers;
with Views;     use Views;

procedure Memo is
   cmMemo : constant := cmUser;

   Application : TApplication;

   procedure Show (Application : in out TApplication'Class) is
      D     : PDialog := NewDialog (10, 3, 56, 16, "Memo");
      Field : constant PMemo := NewMemo (3, 3, 49, 8);
      Bar   : constant PScrollBar := NewScrollBar (52, 3, 8);
   begin
      D.Insert (Field);
      D.Insert (Bar);
      Field.SetScrollBar (Bar);
      D.Insert (NewLabel (3, 2, "~T~ext:", Field));
      D.Insert (NewButton (16, 12, "~O~K", cmOK));
      D.Insert (NewButton (32, 12, "~C~ancel", cmCancel));

      if Application.ExecView (D) = cmOK then
         declare
            Answer : constant Natural := MessageBox
              (Application,
               "You typed" &
               Natural'Wide_Wide_Image (Field.GetText'Length) &
               " characters.");
            pragma Unreferenced (Answer);
         begin
            null;
         end;
      end if;
      Dispose (D);
   end Show;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
   begin
      if Command = cmMemo then
         Show (Application);
      end if;
   end HandleCommand;

begin
   Application.StatusLine.NewStatusKey ("~F2~ Memo", cmMemo, KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Memo;
