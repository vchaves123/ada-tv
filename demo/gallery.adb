with Ada.Directories;
with Ada.Strings.UTF_Encoding.Wide_Wide_Strings;
with Color_Dialogs; use Color_Dialogs;
with Dialogs;    use Dialogs;
with Drivers;    use Drivers;
with File_Dialogs; use File_Dialogs;
with Help;
with Editors;    use Editors;
with Popups;     use Popups;
with Scrollers;  use Scrollers;
with Validators; use Validators;
with Views;      use Views;

package body Gallery is

   --  A box without frame controls that any key or click dismisses.
   type TSplash is new TDialog with null record;

   overriding procedure Draw (D : in out TSplash; P : TPainter);
   overriding procedure HandleEvent (D : in out TSplash; E : in out TEvent);
   overriding function ClosesOutside (D : TSplash) return Boolean;

   overriding procedure Draw (D : in out TSplash; P : TPainter) is
      W : constant Natural := D.Width;
      H : constant Natural := D.Height;

      procedure Centered (Y : Natural; Text : Wide_Wide_String; Fg : TColor) is
      begin
         WriteStr (P, (W - Text'Length) / 2, Y, Text, Fg, LightGray);
      end Centered;
   begin
      FillRect (P, 0, 0, W, H, ' ', Black, LightGray);
      FillRect (P, 1, 0, W - 2, 1, '═', White, LightGray);
      FillRect (P, 1, H - 1, W - 2, 1, '═', White, LightGray);
      FillRect (P, 0, 1, 1, H - 2, '║', White, LightGray);
      FillRect (P, W - 1, 1, 1, H - 2, '║', White, LightGray);
      WriteStr (P, 0, 0, "╔", White, LightGray);
      WriteStr (P, W - 1, 0, "╗", White, LightGray);
      WriteStr (P, 0, H - 1, "╚", White, LightGray);
      WriteStr (P, W - 1, H - 1, "╝", White, LightGray);
      Centered (2, "Welcome", White);
      Centered (4, "Text mode object library in Ada", Black);
      Centered (6, "Press any key", Blue);
   end Draw;

   overriding procedure HandleEvent (D : in out TSplash; E : in out TEvent) is
   begin
      if E.What in evKeyDown | evMouseDown then
         E := (What => evCommand, Command => cmOK, others => <>);
      end if;
   end HandleEvent;

   overriding function ClosesOutside (D : TSplash) return Boolean is (True);

   procedure Splash (Application : in out TApplication'Class) is
      D : PDialog := new TSplash;

      --  closes the box by itself after a while
      task Timer is
         entry Stop;
      end Timer;

      task body Timer is
      begin
         select
            accept Stop;
         or
            delay 5.0;
            Application.PostCommand (cmOK);
            accept Stop;
         end select;
      end Timer;
   begin
      Application.ShowMenuBar (False);
      Application.ShowStatusLine (False);
      Application.SetDeskTopRows (0, 0);
      Application.DeskTop.SetBackground (' ', LightGray, Blue);
      D.SetBounds ((Application.DeskTop.Width - 44) / 2,
                   (Application.DeskTop.Height - 9) / 2, 44, 9);
      D.SetFlags ((others => False));
      declare
         Answer : constant Natural := Application.ExecView (D);
         pragma Unreferenced (Answer);
      begin
         Timer.Stop;
         Dispose (D);
      end;
      Application.DeskTop.SetBackground ('░', LightGray, Blue);
      Application.SetDeskTopRows (1, 1);
      Application.ShowMenuBar (True);
      Application.ShowStatusLine (True);
   end Splash;

   Name_History : constant := 1;

   Accepted : Natural := 0;     --  forms accepted so far

   procedure Form (Application : in out TApplication'Class) is
      D     : PDialog := NewDialog (8, 1, 62, 18, "Validated form");
      Name  : constant PInputLine := NewInputLine (18, 2, 30, MaxLen => 40);
      Age   : constant PInputLine := NewInputLine (18, 4, 8, MaxLen => 3);
      Phone : constant PInputLine := NewInputLine (18, 6, 18, MaxLen => 15);
      State : constant PInputLine := NewInputLine (18, 8, 6, MaxLen => 2);
      Total : constant PParamText :=
        NewParamText (3, 11, 56, "Name accepted {1} time(s).");
      States : Word_Vectors.Vector;
   begin
      States.Append ("SP");
      States.Append ("RJ");
      States.Append ("MG");
      Age.SetValidator (NewRangeValidator (1, 120));
      Phone.SetValidator (NewPXPictureValidator ("(##) #####-####"));
      State.SetValidator (NewStringLookupValidator (States));
      declare
         Image : constant Wide_Wide_String := Natural'Wide_Wide_Image (Accepted);
      begin
         Total.SetParam (1, Image (Image'First + 1 .. Image'Last));
      end;

      D.Insert (Name);
      D.Insert (NewHistory (49, 2, Name, Name_History));
      D.Insert (NewLabel (3, 2, "~N~ame:", Name));
      D.Insert (Age);
      D.Insert (NewLabel (3, 4, "~A~ge (1-120):", Age));
      D.Insert (Phone);
      D.Insert (NewLabel (3, 6, "~P~hone:", Phone));
      D.Insert (State);
      D.Insert (NewLabel (3, 8, "~S~tate:", State));
      D.Insert (NewStaticText (26, 8, "SP, RJ or MG"));
      D.Insert (Total);
      D.Insert (NewButton (18, 14, "~O~K", cmOK, IsDefault => True));
      D.Insert (NewButton (34, 14, "~C~ancel", cmCancel));

      declare
         Answer : constant Natural := Application.ExecView (D);
      begin
         if Answer = cmOK then
            Accepted := Accepted + 1;
         end if;
         Dispose (D);
      end;
   end Form;

   procedure Lists (Application : in out TApplication'Class) is
      D : PDialog := NewDialog (10, 2, 56, 15, "Lists");
      Systems, Services : StringVectors.Vector;
   begin
      Systems.Append ("Solaris");
      Systems.Append ("NetBSD");
      Systems.Append ("illumos");
      Systems.Append ("FreeBSD");
      Systems.Append ("Linux");
      Systems.Append ("OpenBSD");
      Systems.Append ("Plan 9");
      Services.Append ("~S~SH");
      Services.Append ("~N~TP");
      Services.Append ("~M~ail");
      declare
         Sorted : constant PSortedListBox :=
           NewSortedListBox (3, 3, 20, 6, Systems);
         Three  : constant PMultiCheckBoxes :=
           NewMultiCheckBoxes (30, 3, 20, Services, " X?");
      begin
         D.Insert (Sorted);
         D.Insert (NewLabel (3, 2, "~T~ype to search", Sorted));
         D.Insert (Three);
         D.Insert (NewLabel (30, 2, "~O~ff, on, ask", Three));
         D.Insert (NewButton (22, 11, "O~K~", cmOK, IsDefault => True));
         declare
            Answer : constant Natural := Application.ExecView (D);
            pragma Unreferenced (Answer);
         begin
            Dispose (D);
         end;
      end;
   end Lists;

   procedure Viewer (Application : in out TApplication'Class) is
      W    : constant PWindow := NewWindow (6, 2, 60, 16, "Viewer");
      Text : constant PScroller := NewScroller (1, 1, 57, 13);
      Down : constant PScrollBar := NewScrollBar (58, 1, 13);
      Side : constant PScrollBar :=
        NewScrollBar (1, 14, 57, Vertical => False);
   begin
      for I in 1 .. 200 loop
         Text.AddLine
           ("Line" & Integer'Wide_Wide_Image (I)
            & " of a text wider and taller than the window, to be scrolled "
            & "with the keyboard, the wheel or the bars.");
      end loop;
      Text.SetGrowMode ((gfGrowHiX | gfGrowHiY => True, others => False));
      Down.SetGrowMode
        ((gfGrowLoX | gfGrowHiX | gfGrowHiY => True, others => False));
      Side.SetGrowMode
        ((gfGrowLoY | gfGrowHiY | gfGrowHiX => True, others => False));
      W.Insert (Text);
      W.Insert (Down);
      W.Insert (Side);
      Text.SetScrollBars (Side, Down);
      Application.Insert (W);
   end Viewer;

   procedure Notes (Application : in out TApplication'Class) is
      D    : PDialog := NewDialog (10, 2, 56, 16, "Notes");
      Memo : constant PMemo := NewMemo (3, 3, 49, 8);
      Bar  : constant PScrollBar := NewScrollBar (52, 3, 8);
   begin
      D.Insert (Memo);
      D.Insert (Bar);
      Memo.SetScrollBar (Bar);
      D.Insert (NewLabel (3, 2, "~T~ext:", Memo));
      D.Insert (NewButton (16, 12, "~O~K", cmOK));
      D.Insert (NewButton (32, 12, "~C~ancel", cmCancel));
      declare
         Answer : constant Natural := Application.ExecView (D);
         pragma Unreferenced (Answer);
      begin
         Dispose (D);
      end;
   end Notes;

   procedure Edit (Application : in out TApplication'Class;
                   Name        : Wide_Wide_String) is
      W : constant PEditWindow := NewEditWindow (4, 2, 70, 18, Name);
   begin
      W.SetHelpCtx (2);
      Application.Insert (W);
   end Edit;

   procedure Context (Application : in out TApplication'Class;
                      X, Y        : Integer) is
      Menu : constant PMenuPopup := NewMenuPopup;
   begin
      Menu.NewItem ("~T~ile", cmTile);
      Menu.NewItem ("C~a~scade", cmCascade);
      Menu.NewItem ("~Z~oom", cmZoom);
      Menu.NewItem ("~C~lose", cmClose);
      Application.Popup (Menu, X, Y);
   end Context;

   procedure Open (Application : in out TApplication'Class) is
      D : PDialog := PDialog (NewFileDialog ("Open a file"));
   begin
      if Application.ExecView (D) = cmOK then
         Edit (Application, PFileDialog (D).FileName);
      end if;
      Dispose (D);
   end Open;

   procedure Change_Directory (Application : in out TApplication'Class) is
      D : PDialog := PDialog (NewChDirDialog ("Change directory"));
   begin
      if Application.ExecView (D) = cmOK then
         Ada.Directories.Set_Directory
           (Ada.Strings.UTF_Encoding.Wide_Wide_Strings.Encode
              (PFileDialog (D).Directory));
      end if;
      Dispose (D);
   end Change_Directory;

   procedure Colors (Application : in out TApplication'Class) is
      D      : PDialog := PDialog (NewColorDialog);
      Answer : constant Natural := Application.ExecView (D);
      pragma Unreferenced (Answer);
   begin
      Dispose (D);
   end Colors;

   procedure Register_Help is
      LF : constant Wide_Wide_Character := Wide_Wide_Character'Val (10);
   begin
      Help.Register
        (1, "Keys",
         "F10      menu" & LF & "F1       this help" & LF
         & "F5       zoom the window" & LF & "F6       next window" & LF
         & "F8       size and move" & LF & "Alt+1..9 window by number" & LF
         & "Tab      next control" & LF & "Alt+X    exit");
      Help.Register
        (2, "Editor",
         "Ctrl+B   start or end a selection" & LF
         & "Ctrl+A   select all" & LF & "Ctrl+C   copy" & LF
         & "Ctrl+X   cut" & LF & "Ctrl+V   paste" & LF
         & "Ctrl+Z   undo" & LF & "Ctrl+Y   delete the line" & LF
         & "Ctrl+S   save");
      Help.Register
        (3, "Dialogs",
         "Enter presses the default button and Esc cancels." & LF
         & "Alt and the marked letter go to a control." & LF
         & "Down in a field with a button opens its history.");
   end Register_Help;

end Gallery;
