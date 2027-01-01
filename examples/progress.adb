--  A long job in a task of its own, with a progress bar, a log and a Cancel
--  button.  F2 starts it.
with App;           use App;
with Dialogs;       use Dialogs;
with Drivers;       use Drivers;
with Progress_Bars; use Progress_Bars;
with Terminals;     use Terminals;
with Views;         use Views;

procedure Progress is
   cmStart : constant := cmUser;

   Application : TApplication;

   procedure Start (Application : in out TApplication'Class) is
      Steps : constant := 50;

      Log    : constant PWindow := NewWindow (8, 9, 60, 11, "Log");
      Output : constant PTerminal := NewTerminal (1, 1, 58, 9);
      D      : PDialog := NewDialog (19, 1, 40, 8, "Working");
      Bar    : constant PProgressBar := NewProgressBar (3, 2, 34, Total => Steps);

      --  how the dialog tells the task to stop
      protected Cancel is
         procedure Set;
         function Requested return Boolean;
      private
         Flag : Boolean := False;
      end Cancel;

      protected body Cancel is
         procedure Set is
         begin
            Flag := True;
         end Set;

         function Requested return Boolean is (Flag);
      end Cancel;
   begin
      Log.Insert (Output);
      Application.Insert (Log);
      D.Insert (Bar);
      D.Insert (NewButton (15, 5, "~C~ancel", cmCancel));

      declare
         task Worker;

         task body Worker is
         begin
            for I in 1 .. Steps loop
               exit when Cancel.Requested;
               delay 0.1;                  --  one step of the real work
               Output.WriteLine ("Step" & Integer'Wide_Wide_Image (I));
               Bar.SetProgress (I);
            end loop;
            if not Cancel.Requested then
               Application.PostCommand (cmOK);   --  closes the dialog
            end if;
         end Worker;
      begin
         if Application.ExecView (D) /= cmOK then
            Cancel.Set;
         end if;
      end;   --  waits for the task, so it never outlives the bar

      Dispose (D);
   end Start;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
   begin
      if Command = cmStart then
         Start (Application);
      end if;
   end HandleCommand;

begin
   Application.StatusLine.NewStatusKey ("~F2~ Start", cmStart, KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Progress;
