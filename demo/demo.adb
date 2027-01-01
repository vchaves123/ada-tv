with App;     use App;
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Gallery;
with Msg_Box; use Msg_Box;
with Outline; use Outline;
with Progress_Bars; use Progress_Bars;
with Terminals; use Terminals;
with Views;   use Views;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Ada.Characters.Conversions; use Ada.Characters.Conversions;
with Ada.Command_Line;
with Ada.Directories;
with Ada.Environment_Variables;
with Interfaces.C;         use Interfaces.C;
with Interfaces.C.Strings; use Interfaces.C.Strings;

procedure Demo is
   cmNewMachine : constant := cmUser;
   cmAbout      : constant := cmUser + 1;
   cmTree       : constant := cmUser + 2;
   --  one command for each system of the File > Systems submenu
   cmNetBSD     : constant := cmUser + 3;
   cmFreeBSD    : constant := cmUser + 4;
   cmAlmaLinux  : constant := cmUser + 5;
   cmDebian     : constant := cmUser + 6;
   cmJob        : constant := cmUser + 7;
   cmRename     : constant := cmUser + 8;
   cmToggleJob  : constant := cmUser + 9;
   --  the Widgets menu
   cmForm       : constant := cmUser + 10;
   cmLists      : constant := cmUser + 11;
   cmViewer     : constant := cmUser + 12;
   cmNotes      : constant := cmUser + 13;
   cmEdit       : constant := cmUser + 14;
   cmPopup      : constant := cmUser + 15;
   cmOpen       : constant := cmUser + 16;
   cmChDir      : constant := cmUser + 17;
   cmColors     : constant := cmUser + 18;
   cmSplash     : constant := cmUser + 19;

   --  Shown in the status line, to tell which build a screenshot comes from.
   --  Raise it each time a demo is handed out for testing.
   Build : constant Wide_Wide_String := "18";

   Application : TApplication;

   --  The device of the terminal on standard input, such as /dev/ttyE1.
   function Terminal_Name return String is
      function ttyname (Fd : int) return chars_ptr
        with Import, Convention => C, External_Name => "ttyname";
      Name : constant chars_ptr := ttyname (0);
   begin
      return (if Name = Null_Ptr then "unknown" else Value (Name));
   end Terminal_Name;

   --  What is running, from where and on which terminal.
   procedure About (Application : in out TApplication'Class) is
      D : PDialog := NewDialog (6, 3, 68, 14, "About");

      procedure Line (Y : Natural; Label : Wide_Wide_String; Text : String) is
      begin
         D.Insert (NewStaticText (3, Y, Label));
         D.Insert (NewStaticText (15, Y, To_Wide_Wide_String (Text)));
      end Line;
   begin
      D.Insert
        (NewStaticText (3, 2, "Text mode object library in Ada."));
      Line (4, "Build:", To_String (Build));
      Line (5, "Program:", Ada.Command_Line.Command_Name);
      Line (6, "Folder:", Ada.Directories.Current_Directory);
      Line (7, "Terminal:",
            Terminal_Name & " ("
            & Ada.Environment_Variables.Value ("TERM", "no TERM") & ")");
      D.Insert (NewButton (29, 10, "~O~K", cmOK, IsDefault => True));
      declare
         ClosedWith : constant Natural := Application.ExecView (D);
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
         D.Insert (Name);
         D.Insert (NewLabel (3, 2, "Na~m~e:", Name));
         D.Insert (Password);
         D.Insert (NewLabel (3, 4, "~P~assword:", Password));
         D.Insert (ServiceBoxes);
         D.Insert (NewLabel (3, 6, "Ser~v~ices", ServiceBoxes));
         D.Insert (NetworkRadios);
         D.Insert (NewLabel (3, 10, "Net~w~ork", NetworkRadios));
         D.Insert (SystemList);
         D.Insert (NewLabel (28, 6, "S~y~stems", SystemList));
         D.Insert (NewButton (15, 15, "~O~K", cmOK, IsDefault => True));
         D.Insert (NewButton (31, 15, "~C~ancel", cmCancel));

         if Application.ExecView (D) = cmOK then
            declare
               W : constant PWindow := NewWindow (4, 3, 60, 8, "Result");
            begin
               W.Insert (NewStaticText
                           (2, 2, "Name: " & Name.GetData));
               W.Insert (NewStaticText
                           (2, 3, "Systems: " & ChosenSystems));
               W.Insert (NewStaticText
                           (2, 4, "SSH: " &
                              (if ServiceBoxes.Mark (1) then "yes" else "no")));
               W.Insert (NewStaticText
                           (2, 5, "Network: " &
                              (if NetworkRadios.Selected = 1 then "DHCP"
                               else "static")));
               Application.Insert (W);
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
      Tree.AddRoot (Root);

      D.Insert (Tree);
      D.Insert (NewButton (12, 11, "~O~K", cmOK, IsDefault => True));
      D.Insert (NewButton (27, 11, "~C~ancel", cmCancel));

      if Application.ExecView (D) = cmOK then
         declare
            W : constant PWindow := NewWindow (6, 4, 40, 6, "Result");
         begin
            --  read the tree before the dialog is disposed
            W.Insert (NewStaticText
                        (2, 2, "Chosen: " & GetText (Tree.FocusedNode)));
            Application.Insert (W);
         end;
      end if;
      Dispose (D);
   end SystemTree;

   procedure ShowChoice (Application : in out TApplication'Class;
                         Name        : Wide_Wide_String) is
      W : constant PWindow := NewWindow (6, 4, 40, 6, "Result");
   begin
      W.Insert (NewStaticText (2, 2, "Chosen: " & Name));
      Application.Insert (W);
   end ShowChoice;

   --  A long job in a task of its own: the log window can be resized while the
   --  job runs, and after it.  The dialog only shows how far the job is.
   procedure Job (Application : in out TApplication'Class) is
      Steps : constant := 60;

      Log : constant PWindow := NewWindow (8, 9, 60, 12, "Log");
      Output : constant PTerminal := NewTerminal (1, 1, 58, 10);
      D : PDialog := NewDialog (19, 1, 40, 8, "Working");
      Bar : constant PProgressBar := NewProgressBar (3, 2, 34, Total => Steps);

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

         function Requested return Boolean is
         begin
            return Flag;
         end Requested;
      end Cancel;
   begin
      Output.SetGrowMode
        ((gfGrowHiX | gfGrowHiY => True, others => False));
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
               delay 0.1;
               Output.WriteLine ("Step" & Integer'Wide_Wide_Image (I));
               Bar.SetProgress (I);
            end loop;
            if not Cancel.Requested then
               Output.WriteLine ("Done.");
               Application.PostCommand (cmOK);
            end if;
         end Worker;
      begin
         if Application.ExecView (D) /= cmOK then
            Cancel.Set;
         end if;
      end;   --  waits for the worker, so it never outlives the bar
      Dispose (D);
   end Job;

   --  InputBox asks for a name and MessageBox confirms it.
   procedure Rename (Application : in out TApplication'Class) is
      Name : Unbounded_Wide_Wide_String :=
        To_Unbounded_Wide_Wide_String ("machine1");
      Answer : Natural;
   begin
      if InputBox (Application, "Rename", "New name:", Name, Limit => 32)
        /= cmOK
      then
         return;
      end if;
      Answer := MessageBox
        (Application,
         "Rename the machine to """ & To_Wide_Wide_String (Name) & """?",
         mfConfirmation or mfYesNoCancel);
      if Answer /= cmCancel then
         Answer := MessageBox
           (Application,
            (if Answer = cmYes then "The machine was renamed."
             else "Nothing was changed."),
            mfInformation or mfOKButton);
      end if;
   end Rename;

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is
   begin
      case Command is
         when cmNewMachine => NewMachine (Application);
         when cmAbout      => About (Application);
         when cmTree       => SystemTree (Application);
         when cmJob        => Job (Application);
         when cmRename     => Rename (Application);
         when cmToggleJob  =>
            if CommandEnabled (cmJob) then
               DisableCommand (cmJob);
            else
               EnableCommand (cmJob);
            end if;
         when cmNetBSD     => ShowChoice (Application, "NetBSD");
         when cmFreeBSD    => ShowChoice (Application, "FreeBSD");
         when cmAlmaLinux  => ShowChoice (Application, "AlmaLinux");
         when cmDebian     => ShowChoice (Application, "Debian");
         when cmForm       => Gallery.Form (Application);
         when cmLists      => Gallery.Lists (Application);
         when cmViewer     => Gallery.Viewer (Application);
         when cmNotes      => Gallery.Notes (Application);
         when cmEdit       => Gallery.Edit (Application, "notes.txt");
         when cmPopup      => Gallery.Context (Application, 30, 8);
         when cmOpen       => Gallery.Open (Application);
         when cmChDir      => Gallery.Change_Directory (Application);
         when cmColors     => Gallery.Colors (Application);
         when cmSplash     => Gallery.Splash (Application);
         when cmContext    =>
            Gallery.Context
              (Application, Application.ContextX, Application.ContextY);
         when others       => null;
      end case;
   end HandleCommand;

begin
   Application.MenuBar.NewSubMenu ("~F~ile");
   Application.MenuBar.NewItem ("~N~ew machine      F2", cmNewMachine);
   Application.MenuBar.NewItem ("~T~ree             F3", cmTree);
   Application.MenuBar.NewItem ("~J~ob              F4", cmJob);
   Application.MenuBar.NewItem ("~R~ename...", cmRename);
   Application.MenuBar.NewItem ("~D~isable/enable Job", cmToggleJob);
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
   Application.MenuBar.NewSubMenu ("~W~indow");
   Application.MenuBar.NewItem ("~Z~oom         F5", cmZoom);
   Application.MenuBar.NewItem ("~S~ize/move    F8", cmResize);
   Application.MenuBar.NewItem ("~C~lose", cmClose);
   Application.MenuBar.NewSeparator;
   Application.MenuBar.NewItem ("~T~ile", cmTile);
   Application.MenuBar.NewItem ("C~a~scade", cmCascade);
   Application.MenuBar.NewSubMenu ("W~i~dgets");
   Application.MenuBar.NewItem ("~F~orm with validators", cmForm);
   Application.MenuBar.NewItem ("~L~ists", cmLists);
   Application.MenuBar.NewItem ("~V~iewer with scroll bars", cmViewer);
   Application.MenuBar.NewItem ("~M~emo", cmNotes);
   Application.MenuBar.NewItem ("~E~dit notes.txt", cmEdit);
   Application.MenuBar.NewItem ("~P~opup menu", cmPopup);
   Application.MenuBar.NewSeparator;
   Application.MenuBar.NewItem ("~O~pen file...", cmOpen);
   Application.MenuBar.NewItem ("Change ~d~irectory...", cmChDir);
   Application.MenuBar.NewItem ("~C~olors...", cmColors);
   Application.MenuBar.NewSubMenu ("~H~elp");
   Application.MenuBar.NewItem ("~H~elp          F1", cmHelp);
   Application.MenuBar.NewItem ("~S~plash screen", cmSplash);
   Application.MenuBar.NewItem ("~A~bout", cmAbout);
   Gallery.Register_Help;

   Application.StatusLine.NewStatusKey ("~F2~ New", cmNewMachine,
                                        KeyCode => kbF2);
   Application.StatusLine.NewStatusKey ("~F3~ Tree", cmTree, KeyCode => kbF3);
   Application.StatusLine.NewStatusKey ("~F4~ Job", cmJob, KeyCode => kbF4);
   Application.StatusLine.NewStatusKey ("~F10~ Menu", 0);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.StatusLine.NewStatusKey ("Build " & Build, 0);

   --  nothing but the splash screen on the first picture
   Application.ShowMenuBar (False);
   Application.ShowStatusLine (False);
   Application.SetDeskTopRows (0, 0);
   Application.DeskTop.SetBackground (' ', LightGray, Blue);
   Application.PostCommand (cmSplash);
   Application.Run (HandleCommand'Access);
end Demo;
