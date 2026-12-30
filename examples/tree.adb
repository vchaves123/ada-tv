--  TOutline: F2 chooses an entry of a tree.
with App;     use App;
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Outline; use Outline;
with Views;   use Views;

procedure Tree is
   cmChoose : constant := cmUser;

   Application : TApplication;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
      D    : PDialog := NewDialog (15, 3, 50, 15, "Tree");
      View : constant POutline := NewOutline (3, 2, 44, 8);
      Root : constant PNode := NewNode ("Fruits", Expanded => True);
      Red  : constant PNode := NewNode ("Red");
   begin
      --  the outline owns the root, and each node owns its children
      AddChild (Red, NewNode ("Apple"));
      AddChild (Red, NewNode ("Cherry"));
      AddChild (Root, Red);
      AddChild (Root, NewNode ("Banana"));
      View.AddRoot (Root);
      D.Insert (View);
      D.Insert (NewButton (12, 11, "~O~K", cmOK, IsDefault => True));
      D.Insert (NewButton (27, 11, "~C~ancel", cmCancel));

      if Command = cmChoose and then Application.ExecView (D) = cmOK then
         declare
            W : constant PWindow := NewWindow (20, 6, 40, 6, "Result");
         begin
            W.Insert (NewStaticText
                        (3, 2, "Chosen: " & GetText (View.FocusedNode)));
            Application.Insert (W);
         end;
      end if;
      Dispose (D);   --  destroys the tree too
   end HandleCommand;
begin
   Application.StatusLine.NewStatusKey ("~F2~ Tree", cmChoose,
                                        KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Tree;
