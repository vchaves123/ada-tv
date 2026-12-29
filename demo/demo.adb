with App;     use App;
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Views;   use Views;

procedure Demo is
   cmNewMachine : constant := cmUser;
   cmAbout      : constant := cmUser + 1;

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
         SystemList : constant PListBox := NewListBox (28, 7, 26, 4, Systems);
      begin
         Insert (D.all, NewStaticText (3, 2, "Name:"));
         Insert (D.all, Name);
         Insert (D.all, NewStaticText (3, 4, "Password:"));
         Insert (D.all, Password);
         Insert (D.all, NewStaticText (3, 6, "Services"));
         Insert (D.all, ServiceBoxes);
         Insert (D.all, NewStaticText (3, 10, "Network"));
         Insert (D.all, NetworkRadios);
         Insert (D.all, NewStaticText (28, 6, "System"));
         Insert (D.all, SystemList);
         Insert (D.all, NewButton (15, 15, "~O~K", cmOK, IsDefault => True));
         Insert (D.all, NewButton (31, 15, "~C~ancel", cmCancel));

         if ExecView (Application, D) = cmOK then
            declare
               W : constant PWindow := NewWindow (4, 3, 40, 8, "Result");
            begin
               Insert (W.all, NewStaticText
                         (2, 2, "Name: " & GetData (Name.all)));
               Insert (W.all, NewStaticText
                         (2, 3, "System: " & Systems (SystemList.Item)));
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

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
   begin
      case Command is
         when cmNewMachine => NewMachine (Application);
         when cmAbout      => About (Application);
         when others       => null;
      end case;
   end HandleCommand;

begin
   Application.MenuBar.NewSubMenu ("~F~ile");
   Application.MenuBar.NewItem ("~N~ew machine      F2", cmNewMachine);
   Application.MenuBar.NewItem ("E~x~it          Alt-X", cmQuit);
   Application.MenuBar.NewSubMenu ("~H~elp");
   Application.MenuBar.NewItem ("~A~bout", cmAbout);

   Application.StatusLine.NewStatusKey ("~F2~ New", cmNewMachine,
                                        KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~F10~ Menu", 0);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');

   Application.Run (HandleCommand'Access);
end Demo;
