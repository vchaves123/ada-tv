--  A sorted list searched by typing, check boxes with three states and a text
--  with parameters.  F2 opens the dialog.
with App;     use App;
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Msg_Box; use Msg_Box;
with Views;   use Views;

procedure Lists is
   cmLists : constant := cmUser;

   Application : TApplication;

   procedure Show (Application : in out TApplication'Class) is
      Fruits, Toppings : StringVectors.Vector;
      D : PDialog := NewDialog (10, 3, 58, 15, "Lists");
   begin
      Fruits.Append ("Mango");
      Fruits.Append ("Apple");
      Fruits.Append ("Cherry");
      Fruits.Append ("Banana");
      Toppings.Append ("~H~oney");
      Toppings.Append ("~C~ream");

      declare
         List  : constant PSortedListBox :=
           NewSortedListBox (3, 3, 22, 5, Fruits);
         --  one character for each state: off, on, maybe
         Boxes : constant PMultiCheckBoxes :=
           NewMultiCheckBoxes (30, 3, 22, Toppings, " X?");
         Total : constant PParamText :=
           NewParamText (3, 9, 50, "{1} fruits, {2} toppings.");
      begin
         Total.SetParam (1, "4");
         Total.SetParam (2, "2");
         D.Insert (List);
         D.Insert (NewLabel (3, 2, "~T~ype to search", List));
         D.Insert (Boxes);
         D.Insert (NewLabel (30, 2, "T~o~ppings", Boxes));
         D.Insert (Total);
         D.Insert (NewButton (23, 11, "O~K~", cmOK, IsDefault => True));

         if Application.ExecView (D) = cmOK then
            declare
               Answer : constant Natural := MessageBox
                 (Application,
                  "Honey is in state" &
                  Natural'Wide_Wide_Image (Boxes.State (1)) & ".");
               pragma Unreferenced (Answer);
            begin
               null;
            end;
         end if;
      end;
      Dispose (D);
   end Show;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
   begin
      if Command = cmLists then
         Show (Application);
      end if;
   end HandleCommand;

begin
   Application.StatusLine.NewStatusKey ("~F2~ Lists", cmLists, KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Lists;
