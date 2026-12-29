with App;     use App;
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Outline; use Outline;
with Views;   use Views;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;

procedure Demo is
   cmNewMachine : constant := cmUser;
   cmAbout      : constant := cmUser + 1;
   cmTree       : constant := cmUser + 2;
   --  one command for each system of the File > Systems submenu
   cmNetBSD     : constant := cmUser + 3;
   cmFreeBSD    : constant := cmUser + 4;
   cmAlmaLinux  : constant := cmUser + 5;
   cmDebian     : constant := cmUser + 6;

   Application : TApplication;

   procedure About (Application : in out TApplication'Class) is
      D : PDialog := NewDialog (18, 5, 44, 9, "About");
   begin
      Insert (D.all, NewStaticText (3, 2, "Text mode object library."));
      Insert (D.all, NewStaticText (3, 3, "Written in Ada."));
      Insert (D.all, NewButton (17, 5, "~O~K", cmOK, IsDefault => True));
      declare
         ClosedWith : constant Natural := ExecView (Application, D);
         pragma Unreferenced (ClosedWith);
      begin
         null;
      end;
      Dispose (D);
   end About;

   procedure NewMachine (Application : in out TApplication'Class) is
      D : PDialog := NewDialog (10, 1, 58, 19, "New machine");
      Name     : constant PInputLine := NewInputLine (20, 2, 30, MaxLen => 63);
      Password : constant PInputLine :=
        NewInputLine (20, 4, 30, Password => True);
      Services, Systems, Networks : StringVectors.Vector;
   begin
      Services.Append ("~S~SH");
      Services.Append ("~N~TP");
      Networks.Append ("~D~HCP");
      Networks.Append ("S~t~atic");
      Systems.Append ("NetBSD");
      Systems.Append ("FreeBSD");
      Systems.Append ("OpenBSD");
      Systems.Append ("Linux");
      Systems.Append ("illumos");
      Systems.Append ("Other");

      declare
         ServiceBoxes : constant PCheckBoxes :=
           NewCheckBoxes (3, 7, 20, Services);
         NetworkRadios : constant PRadioButtons :=
           NewRadioButtons (3, 11, 20, Networks);
         SystemList : constant PListBox :=
           NewListBox (28, 7, 26, 4, Systems, Multiple => True);

         --  marked systems, separated by commas
         function ChosenSystems return Wide_Wide_String is
            Chosen : Unbounded_Wide_Wide_String;
         begin
            for I in 1 .. Natural (Systems.Length) loop
               if SystemList.IsSelected (I) then
                  if Length (Chosen) > 0 then
                     Append (Chosen, ", ");
                  end if;
                  Append (Chosen, Systems (I));
               end if;
            end loop;
            return (if Length (Chosen) = 0 then "none"
                    else To_Wide_Wide_String (Chosen));
         end ChosenSystems;
      begin
         Insert (D.all, NewStaticText (3, 2, "Name:"));
         Insert (D.all, Name);
         Insert (D.all, NewStaticText (3, 4, "Password:"));
         Insert (D.all, Password);
         Insert (D.all, NewStaticText (3, 6, "Services"));
         Insert (D.all, ServiceBoxes);
         Insert (D.all, NewStaticText (3, 10, "Network"));
         Insert (D.all, NetworkRadios);
         Insert (D.all, NewStaticText (28, 6, "Systems"));
         Insert (D.all, SystemList);
         Insert (D.all, NewButton (15, 15, "~O~K", cmOK, IsDefault => True));
         Insert (D.all, NewButton (31, 15, "~C~ancel", cmCancel));

         if ExecView (Application, D) = cmOK then
            declare
               W : constant PWindow := NewWindow (4, 3, 60, 8, "Result");
            begin
               Insert (W.all, NewStaticText
                         (2, 2, "Name: " & GetData (Name.all)));
               Insert (W.all, NewStaticText
                         (2, 3, "Systems: " & ChosenSystems));
               Insert (W.all, NewStaticText
                         (2, 4, "SSH: " &
                            (if ServiceBoxes.Mark (1) then "yes" else "no")));
               Insert (W.all, NewStaticText
                         (2, 5, "Network: " &
                            (if Selected (NetworkRadios.all) = 1 then "DHCP"
                             else "static")));
               Insert (Application, W);
            end;
         end if;
      end;
      Dispose (D);
   end NewMachine;

   procedure SystemTree (Application : in out TApplication'Class) is
      D    : PDialog := NewDialog (15, 2, 50, 15, "Tree");
      Tree : constant POutline := NewOutline (3, 2, 44, 8);
      Root : constant PNode := NewNode ("Systems", Expanded => True);

      procedure AddFamily (Family, First, Second : Wide_Wide_String;
                           Third : Wide_Wide_String := "") is
         Node : constant PNode := NewNode (Family);
      begin
         AddChild (Node, NewNode (First));
         AddChild (Node, NewNode (Second));
         if Third /= "" then
            AddChild (Node, NewNode (Third));
         end if;
         AddChild (Root, Node);
      end AddFamily;
   begin
      AddFamily ("BSD", "NetBSD", "FreeBSD", "OpenBSD");
      AddFamily ("Linux", "AlmaLinux", "Debian", "Ubuntu");
      AddFamily ("illumos", "OmniOS", "OpenIndiana");
      AddRoot (Tree.all, Root);

      Insert (D.all, Tree);
      Insert (D.all, NewButton (12, 11, "~O~K", cmOK, IsDefault => True));
      Insert (D.all, NewButton (27, 11, "~C~ancel", cmCancel));

      if ExecView (Application, D) = cmOK then
         declare
            W : constant PWindow := NewWindow (6, 4, 40, 6, "Result");
         begin
            --  read the tree before the dialog is disposed
            Insert (W.all, NewStaticText
                      (2, 2, "Chosen: " & GetText (FocusedNode (Tree.all))));
            Insert (Application, W);
         end;
      end if;
      Dispose (D);
   end SystemTree;

   procedure ShowChoice (Application : in out TApplication'Class;
                         Name        : Wide_Wide_String) is
      W : constant PWindow := NewWindow (6, 4, 40, 6, "Result");
   begin
      Insert (W.all, NewStaticText (2, 2, "Chosen: " & Name));
      Insert (Application, W);
   end ShowChoice;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
   begin
      case Command is
         when cmNewMachine => NewMachine (Application);
         when cmAbout      => About (Application);
         when cmTree       => SystemTree (Application);
         when cmNetBSD     => ShowChoice (Application, "NetBSD");
         when cmFreeBSD    => ShowChoice (Application, "FreeBSD");
         when cmAlmaLinux  => ShowChoice (Application, "AlmaLinux");
         when cmDebian     => ShowChoice (Application, "Debian");
         when others       => null;
      end case;
   end HandleCommand;

begin
   Application.MenuBar.NewSubMenu ("~F~ile");
   Application.MenuBar.NewItem ("~N~ew machine      F2", cmNewMachine);
   Application.MenuBar.NewItem ("~T~ree             F3", cmTree);
   Application.MenuBar.BeginSubMenu ("~S~ystems");
   Application.MenuBar.NewItem ("~N~etBSD", cmNetBSD);
   Application.MenuBar.NewItem ("~F~reeBSD", cmFreeBSD);
   Application.MenuBar.NewSeparator;
   Application.MenuBar.BeginSubMenu ("~L~inux");
   Application.MenuBar.NewItem ("~A~lmaLinux", cmAlmaLinux);
   Application.MenuBar.NewItem ("~D~ebian", cmDebian);
   Application.MenuBar.EndSubMenu;
   Application.MenuBar.EndSubMenu;
   Application.MenuBar.NewSeparator;
   Application.MenuBar.NewItem ("E~x~it          Alt-X", cmQuit);
   Application.MenuBar.NewSubMenu ("~H~elp");
   Application.MenuBar.NewItem ("~A~bout", cmAbout);

   Application.StatusLine.NewStatusKey ("~F2~ New", cmNewMachine,
                                        KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~F3~ Tree", cmTree, KeyCode => kbF3);
   Application.StatusLine.NewStatusKey ("~F10~ Menu", 0);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');

   Application.Run (HandleCommand'Access);
end Demo;
