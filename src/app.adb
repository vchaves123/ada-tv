with Ada.Containers.Vectors;
with Ada.Exceptions;          use Ada.Exceptions;
with Help;                    use Help;
with Locking;

--  Run starts an interface task, the only one that reads the keyboard and draws.
--  The task that called Run runs OnCommand, taking commands from a queue, so the
--  screen keeps working while a handler is busy.  Views are shared between the
--  two under one lock, held by the interface task except while it waits.
package body App is

   procedure Lock (Self : in out TApplication) is
      pragma Unreferenced (Self);
   begin
      Locking.Lock;
   end Lock;

   procedure Unlock (Self : in out TApplication) is
      pragma Unreferenced (Self);
   begin
      Locking.Changed;
      Locking.Unlock;
   end Unlock;

   --  A command waiting for the program's task.  Those from the screen carry the
   --  dialog that was open.
   type TQueued is record
      Command : Natural;
      Dialog  : PDialog;
      Posted  : Boolean;
   end record;

   package CommandVectors is new Ada.Containers.Vectors (Positive, TQueued);

   protected Commands is
      procedure Put (Item : TQueued);

      --  Takes the next command for Dialog (null for Run), 0 if none.
      procedure Take (Dialog : PDialog; Command : out Natural);

      --  While the interface task runs a dialog, Run takes nothing.
      procedure Hold;
      procedure Resume (Dialog : PDialog);

      --  Returns after a Put or a Stop.
      entry Wait;

      --  Ends the interface task, or says that it failed.
      procedure Stop;
      procedure Fail (Error : Exception_Occurrence);
      procedure Reset;
      procedure Clear;
      function Stopping return Boolean;
      function Failed return Boolean;
      procedure Raise_Failure;
   private
      Queue   : CommandVectors.Vector;
      News    : Boolean := False;
      Stopped : Boolean := False;
      Broken  : Boolean := False;
      Failure : Exception_Occurrence;
      Held    : Natural := 0;       --  dialogs run by the interface task
   end Commands;

   protected body Commands is

      procedure Put (Item : TQueued) is
      begin
         Queue.Append (Item);
         News := True;
      end Put;

      --  A dialog takes what closes it; what was chosen in it and does not is
      --  dropped, and the rest waits for Run.
      procedure Take (Dialog : PDialog; Command : out Natural) is
         I : Positive := 1;
      begin
         Command := 0;
         News := False;
         if Dialog = null and then Held > 0 then
            return;
         end if;
         while I <= Natural (Queue.Length) loop
            declare
               Item : constant TQueued := Queue (I);
            begin
               --  Run never takes what was chosen in a dialog
               if (Dialog = null and then Item.Dialog = null)
                 or else (Item.Command in cmOK | cmCancel | cmClose | cmYes | cmNo
                          and then (Item.Posted or else Item.Dialog = Dialog))
               then
                  Command := Item.Command;
                  Queue.Delete (I);
                  return;
               elsif not Item.Posted and then Item.Dialog = Dialog then
                  Queue.Delete (I);
               else
                  I := I + 1;
               end if;
            end;
         end loop;
      end Take;

      procedure Hold is
      begin
         Held := Held + 1;
      end Hold;

      --  also drops what is left of the dialog, and wakes Run
      procedure Resume (Dialog : PDialog) is
      begin
         for I in reverse 1 .. Natural (Queue.Length) loop
            if Queue (I).Dialog = Dialog then
               Queue.Delete (I);
            end if;
         end loop;
         Held := Held - 1;
         News := True;
      end Resume;

      entry Wait when News or Broken is
      begin
         News := False;
      end Wait;

      procedure Stop is
      begin
         Stopped := True;
      end Stop;

      procedure Fail (Error : Exception_Occurrence) is
      begin
         Save_Occurrence (Failure, Error);
         Broken := True;
      end Fail;

      procedure Clear is
      begin
         Queue.Clear;
      end Clear;

      --  keeps what was posted before Run
      procedure Reset is
      begin
         News := False;
         Stopped := False;
         Broken := False;
         Held := 0;
      end Reset;

      function Stopping return Boolean is (Stopped);
      function Failed return Boolean is (Broken);

      procedure Raise_Failure is
      begin
         Reraise_Occurrence (Failure);
      end Raise_Failure;

   end Commands;

   procedure PostCommand (Self : in out TApplication; Command : Natural) is
      pragma Unreferenced (Self);
   begin
      if Command /= 0 then
         Commands.Put ((Command, null, True));
      end if;
   end PostCommand;

   function DeskTop (Self : in out TApplication'Class) return PDeskTop is
     (Self.Desk'Unchecked_Access);

   function MenuBar (Self : in out TApplication'Class) return PMenuBar is
     (Self.Bar'Unchecked_Access);

   function StatusLine (Self : in out TApplication'Class) return PStatusLine is
     (Self.Status'Unchecked_Access);

   overriding procedure Draw (D : in out TDeskTop; P : TPainter) is
   begin
      FillRect (P, 0, 0, D.Width, D.Height, D.Pattern, D.Ink, D.Paper);
      TGroup (D).Draw (P);
   end Draw;

   procedure SetBackground (D : in out TDeskTop'Class;
                            Pattern : Wide_Wide_Character; Fg, Bg : TColor) is
      Hold : Locking.Guard (Changes => True);
   begin
      D.Pattern := Pattern;
      D.Ink := Fg;
      D.Paper := Bg;
   end SetBackground;

   --  A window of the desktop that takes a number and can be arranged.
   function Is_Plain_Window (V : PView) return Boolean is
     (V.all in TWindow'Class and then V.all not in TDialog'Class);

   overriding procedure HandleEvent (D : in out TDeskTop; E : in out TEvent) is
      --  leaving a window ends its move or resize
      procedure Leave is
      begin
         if D.Current /= null and then D.Current.all in TWindow'Class then
            TWindow'Class (D.Current.all).EndResize;
         end if;
      end Leave;
   begin
      if E.What = evKeyDown and then E.Alt and then E.CharCode in '1' .. '9'
      then
         declare
            Wanted : constant Natural :=
              Wide_Wide_Character'Pos (E.CharCode)
              - Wide_Wide_Character'Pos ('0');
            Target : PView;
         begin
            for I in 1 .. D.ChildCount loop
               if Is_Plain_Window (D.Child (I))
                 and then TWindow'Class (D.Child (I).all).Number = Wanted
               then
                  Target := D.Child (I);
               end if;
            end loop;
            if Target /= null then
               if Target /= D.Current then
                  Leave;
                  D.MakeFirst (Target);
               end if;
               E.What := evNothing;
               return;
            end if;
         end;
      end if;
      if E.What = evMouseDown then
         declare
            Target : PView;
         begin
            for I in reverse 1 .. D.ChildCount loop
               if Contains (D.Child (I).all, E.X, E.Y) then
                  Target := D.Child (I);
                  exit;
               end if;
            end loop;
            --  only reorder after the list has been traversed
            if Target /= null then
               if Target /= D.Current then
                  Leave;
               end if;
               D.MakeFirst (Target);
            end if;
         end;
      elsif E.What = evKeyDown and then E.KeyCode = kbF6
        and then D.ChildCount > 0
      then
         Leave;
         D.MakeFirst (D.Child (1));
         E.What := evNothing;
         return;
      end if;
      TGroup (D).HandleEvent (E);
      --  the title never leaves the visible area
      for I in 1 .. D.ChildCount loop
         declare
            F : constant PView := D.Child (I);
         begin
            F.MoveTo (Integer'Max (6 - F.Width, Integer'Min (F.X, D.Width - 6)),
                      Integer'Max (0, Integer'Min (F.Y, D.Height - 1)));
         end;
      end loop;
   end HandleEvent;

   --  TApplication ---------------------------------------------------------

   procedure Layout (Self : in out TApplication'Class) is
   begin
      Self.Bar.SetBounds (0, 0, ScreenWidth, 1);
      Self.Desk.SetBounds
        (0, Self.Above, ScreenWidth,
         Integer'Max (0, ScreenHeight - Self.Above - Self.Below));
      Self.Status.SetBounds (0, ScreenHeight - 1, ScreenWidth, 1);
   end Layout;

   --  Places the three areas again after one of them changed.
   procedure Rearrange (Self : in out TApplication'Class) is
   begin
      if Self.Running then
         Layout (Self);
      end if;
   end Rearrange;

   procedure ShowMenuBar (Self : in out TApplication; Shown : Boolean) is
   begin
      Self.Lock;
      Self.Has_Bar := Shown;
      Self.Unlock;
   end ShowMenuBar;

   procedure ShowStatusLine (Self : in out TApplication; Shown : Boolean) is
   begin
      Self.Lock;
      Self.Has_Status := Shown;
      Self.Unlock;
   end ShowStatusLine;

   procedure SetDeskTopRows (Self : in out TApplication;
                             Above, Below : Natural) is
   begin
      Self.Lock;
      Self.Above := Above;
      Self.Below := Below;
      Rearrange (Self);
      Self.Unlock;
   end SetDeskTopRows;

   --  Gives the lowest free number to each window that has none.
   procedure Number_Windows (Desk : in out TDeskTop) is
      Used : array (1 .. 9) of Boolean := (others => False);
   begin
      for I in 1 .. Desk.ChildCount loop
         if Is_Plain_Window (Desk.Child (I)) then
            declare
               N : constant Natural :=
                 TWindow'Class (Desk.Child (I).all).Number;
            begin
               if N in Used'Range then
                  Used (N) := True;
               end if;
            end;
         end if;
      end loop;
      for I in 1 .. Desk.ChildCount loop
         if Is_Plain_Window (Desk.Child (I))
           and then TWindow'Class (Desk.Child (I).all).Number = 0
         then
            for N in Used'Range loop
               if not Used (N) then
                  Used (N) := True;
                  TWindow'Class (Desk.Child (I).all).SetNumber (N);
                  exit;
               end if;
            end loop;
         end if;
      end loop;
   end Number_Windows;

   --  cmTile and cmCascade, for the windows that can move and grow.
   procedure Arrange (Desk : in out TDeskTop; Command : Natural) is
      List  : array (1 .. Desk.ChildCount) of PWindow;
      Count : Natural := 0;
      Wide  : constant Natural := Desk.Width;
      High  : constant Natural := Desk.Height;
      Cols  : Positive := 1;
   begin
      for I in 1 .. Desk.ChildCount loop
         if Is_Plain_Window (Desk.Child (I)) then
            declare
               W : constant PWindow :=
                 TWindow'Class (Desk.Child (I).all)'Unchecked_Access;
            begin
               if W.HasFlag (wfMove) and then W.HasFlag (wfGrow) then
                  if W.IsZoomed then
                     W.Zoom (Wide, High);
                  end if;
                  Count := Count + 1;
                  List (Count) := W;
               end if;
            end;
         end if;
      end loop;
      if Count = 0 then
         return;
      end if;
      if Command = cmCascade then
         for I in 1 .. Count loop
            List (I).Locate (I - 1, I - 1,
                             Wide - (Count - 1), High - (Count - 1));
         end loop;
         return;
      end if;
      while Cols * Cols < Count loop
         Cols := Cols + 1;
      end loop;
      declare
         --  the first columns get one window less when the count is uneven
         Rows  : constant Positive := (Count + Cols - 1) / Cols;
         Short : constant Natural := Cols * Rows - Count;
         Next  : Positive := 1;
      begin
         for C in 0 .. Cols - 1 loop
            declare
               Here : constant Positive :=
                 (if C < Short then Rows - 1 else Rows);
               Left : constant Natural := C * Wide / Cols;
            begin
               for R in 0 .. Here - 1 loop
                  List (Next).Locate
                    (Left, R * High / Here,
                     (C + 1) * Wide / Cols - Left,
                     (R + 1) * High / Here - R * High / Here);
                  Next := Next + 1;
               end loop;
            end;
         end loop;
      end;
   end Arrange;

   --  cmZoom and cmResize, for the dialog or the current window; cmTile and
   --  cmCascade, for the desktop.
   procedure Window_Command (Self    : in out TApplication'Class;
                             Command : Natural) is
      V : constant PView :=
        (if Self.Modal /= null then PView (Self.Modal)
         else Self.Desk.Current);
   begin
      if Command in cmTile | cmCascade then
         if Self.Modal = null then
            Arrange (Self.Desk, Command);
         end if;
         return;
      end if;
      if V = null or else V.all not in TWindow'Class then
         return;
      end if;
      if Command = cmZoom then
         TWindow'Class (V.all).Zoom (Self.Desk.Width, Self.Desk.Height);
      else
         StartResize
           (TWindow'Class (V.all), Self.Desk.Width, Self.Desk.Height);
      end if;
   end Window_Command;

   procedure Redraw (Self : in out TApplication'Class) is
      Base : constant TPainter := ScreenPainter;
      P    : TPainter := Base;
   begin
      Number_Windows (Self.Desk);
      --  rows that nothing covers are left black
      if Self.Above > 0 and then not (Self.Above = 1 and then Self.Has_Bar)
      then
         FillRect (Base, 0, 0, ScreenWidth, Self.Above, ' ', LightGray, Black);
      end if;
      if Self.Below > 0 and then not (Self.Below = 1 and then Self.Has_Status)
      then
         FillRect (Base, 0, ScreenHeight - Self.Below, ScreenWidth, Self.Below,
                   ' ', LightGray, Black);
      end if;
      P.Y0 := Self.Desk.Y;
      P.Top := Self.Desk.Y;
      P.Bottom := Self.Desk.Y + Self.Desk.Height;
      Self.Desk.Draw (P);
      if Self.Has_Status then
         P := Base;
         P.Y0 := Self.Status.Y;
         Self.Status.Draw (P);
      end if;
      if Self.Has_Bar then
         Self.Bar.Draw (Base);
      end if;
      UpdateScreen;
   end Redraw;

   --  Topic of the innermost focused view that has one.
   function Focused_Topic (Self : in out TApplication'Class) return Natural is
      V     : PView := (if Self.Modal /= null then PView (Self.Modal)
                        else Self.Desk.Current);
      Topic : Natural := 0;
   begin
      while V /= null loop
         if V.HelpCtx /= 0 then
            Topic := V.HelpCtx;
         end if;
         exit when V.all not in TGroup'Class;
         V := TGroup'Class (V.all).Current;
      end loop;
      return Topic;
   end Focused_Topic;

   --  Asks for the help window, unless it is already on top.
   procedure Show_Help (Self : in out TApplication'Class) is
   begin
      if Help.Available and then
        (Self.Modal = null or else Self.Modal.all not in THelpWindow'Class)
      then
         RequestPopup (PDialog (NewHelpWindow (Focused_Topic (Self))));
      end if;
   end Show_Help;

   --  Takes the event to whoever must handle it; it may come back as a command.
   procedure Dispatch (Self : in out TApplication'Class; E : in out TEvent) is
      Mouse : constant Boolean :=
        E.What in evMouseDown | evMouseMove | evMouseUp | evMouseWheel;
   begin
      if E.What = evResize then
         Layout (Self);
         return;
      end if;

      --  no view sees the right button
      if E.What = evMouseDown and then E.Right then
         if Self.Modal = null and then not Self.Bar.IsOpen then
            Self.Click_X := Natural'Max (0, E.X);
            Self.Click_Y := Natural'Max (0, E.Y);
            E := (What => evCommand, Command => cmContext, others => <>);
         else
            E.What := evNothing;
         end if;
         return;
      end if;

      if Self.Modal /= null then
         if Mouse then
            E.Y := E.Y - Self.Desk.Y;
            --  clicks outside the dialog are ignored
            if E.What in evMouseDown | evMouseWheel
              and then not Self.Modal.Contains (E.X, E.Y)
              and then not (E.What = evMouseDown
                            and then Self.Modal.ClosesOutside)
            then
               return;
            end if;
            E.X := E.X - Self.Modal.X;
            E.Y := E.Y - Self.Modal.Y;
         end if;
         if E.What = evMouseDown and then Self.Modal.ClosesOutside
           and then (E.X not in 0 .. Self.Modal.Width - 1
                     or else E.Y not in 0 .. Self.Modal.Height - 1)
         then
            E := (What => evCommand, Command => cmCancel, others => <>);
            return;
         end if;
         Self.Modal.HandleEvent (E);
         Self.Modal.MoveTo
           (Integer'Max (6 - Self.Modal.Width,
                         Integer'Min (Self.Modal.X, Self.Desk.Width - 6)),
            Integer'Max (0, Integer'Min (Self.Modal.Y, Self.Desk.Height - 1)));
         return;
      end if;

      if Self.Has_Bar
        and then (Self.Bar.IsOpen or else (Mouse and then E.Y = 0)
                  or else (E.What = evKeyDown
                           and then (E.Alt or else E.KeyCode = kbF10)))
      then
         Self.Bar.HandleEvent (E);
      end if;
      if Self.Has_Status
        and then ((E.What = evMouseDown and then E.Y = Self.Status.Y)
                  or else E.What = evKeyDown)
      then
         Self.Status.HandleEvent (E);
      end if;
      if E.What = evKeyDown or else Mouse then
         if Mouse then
            E.Y := E.Y - Self.Desk.Y;
         end if;
         Self.Desk.HandleEvent (E);
      end if;
   end Dispatch;

   --  One turn of the interface: draws, waits for an event without the lock and
   --  dispatches it.  Called with the lock held once or more.
   procedure Step (Self : in out TApplication'Class) is
      E     : TEvent;
      Depth : Natural;
   begin
      Redraw (Self);
      Locking.Drop (Depth);
      E := GetEvent;
      Locking.Restore (Depth);
      if E.What = evNothing then
         Self.Idle;
      else
         Dispatch (Self, E);
         --  F1 that no view used
         if E.What = evKeyDown and then E.KeyCode = kbF1 then
            E := (What => evCommand, Command => cmHelp, others => <>);
         end if;
         if E.What = evCommand and then E.Command = cmHelp
           and then CommandEnabled (cmHelp)
         then
            Show_Help (Self);
            E.What := evNothing;
         end if;
         declare
            --  a list asked for by a control
            Popup : PDialog := TakePopup;
         begin
            if Popup /= null then
               Popup.MoveTo (Popup.X, Popup.Y - Self.Desk.Y);
               Self.PostCommand
                 (Popup.Closed (Self.ExecView (Popup)));
               Dispose (Popup);
            end if;
         end;
         if E.What = evCommand and then not CommandEnabled (E.Command) then
            null;
         elsif E.What = evCommand
           and then E.Command in cmZoom | cmResize | cmTile | cmCascade
         then
            Window_Command (Self, E.Command);
         elsif E.What = evCommand and then E.Command /= 0 then
            Commands.Put ((E.Command, Self.Modal, False));
         end if;
      end if;
   end Step;

   function ExecView (Self : in out TApplication'Class;
                      D    : not null PDialog) return Natural is
      Previous : PDialog;
      Command  : Natural;
      Depth    : Natural := 0;
      In_Interface : constant Boolean := Locking.In_Interface;
   begin
      Self.Lock;
      Previous := Self.Modal;
      Self.Desk.Insert (D);
      Self.Desk.SetCurrent (D);
      Self.Modal := D;
      if In_Interface then
         Commands.Hold;
      else
         --  even if the caller had locked, the interface must go on
         Locking.Drop (Depth);
         Wake;
      end if;
      loop
         Commands.Take (D, Command);
         if Command /= 0 then
            declare
               Accepted : Boolean;
            begin
               Self.Lock;
               Accepted := D.Valid (Command);
               Self.Unlock;
               exit when Accepted;
            end;
         elsif In_Interface then
            --  called from Idle or from a view: this task runs the dialog
            Step (Self);
         else
            Commands.Wait;
            if Commands.Failed then
               Commands.Raise_Failure;
            end if;
         end if;
      end loop;
      if In_Interface then
         Commands.Resume (D);
      else
         Locking.Restore (Depth);
      end if;
      Self.Modal := Previous;
      Self.Desk.Delete (D);
      Self.Unlock;
      return Command;
   end ExecView;

   function ContextX (Self : TApplication'Class) return Natural is
     (Self.Click_X);

   function ContextY (Self : TApplication'Class) return Natural is
     (Self.Click_Y);

   procedure Popup (Self : in out TApplication'Class; Menu : PMenuPopup;
                    X, Y : Integer) is
      D : PDialog := PDialog (Menu);
   begin
      --  kept on the screen
      D.MoveTo
        (Integer'Max (0, Integer'Min (X, ScreenWidth - D.Width)),
         Integer'Max (0, Integer'Min (Y - Self.Desk.Y,
                                      Self.Desk.Height - D.Height)));
      if Self.ExecView (D) = cmOK then
         Self.PostCommand (Menu.Chosen);
      end if;
      Dispose (D);
   end Popup;

   procedure Insert (Self : in out TApplication'Class; W : access TView'Class) is
   begin
      Self.Lock;
      Self.Desk.Insert (W);
      Self.Desk.SetCurrent (W);
      Self.Unlock;
   end Insert;

   procedure Dispose (D : in out PDialog) is
      V : PView := PView (D);
   begin
      Dispose (V);
      D := null;
   end Dispose;

   procedure Run
     (Self      : in out TApplication;
      OnCommand : not null access procedure
                    (Self : in out TApplication'Class; Command : Natural))
   is
      --  Handles one command of Run, with the lock released in OnCommand.
      procedure Obey (Command : Natural) is
         Depth : Natural;
      begin
         case Command is
            when cmQuit => Self.Quit := True;
            when cmZoom | cmResize | cmTile | cmCascade =>  --  PostCommand
               Self.Lock;
               Window_Command (Self, Command);
               Self.Unlock;
            when cmClose =>
               Self.Lock;
               --  a menu or status key may send it to a window without wfClose
               if Self.Desk.Current /= null
                 and then (Self.Desk.Current.all not in TWindow'Class
                           or else TWindow'Class
                                     (Self.Desk.Current.all).HasFlag (wfClose))
               then
                  declare
                     W : PView := Self.Desk.Current;
                  begin
                     Self.Desk.Delete (W);
                     Dispose (W);
                  end;
               end if;
               Self.Unlock;
            when others =>
               OnCommand (Self, Command);
               Locking.Drop (Depth);   --  a Lock left behind
               Wake;
         end case;
      end Obey;

   begin
      InitVideo;
      Self.Running := True;
      Layout (Self);
      Commands.Reset;
      declare
         task Interface_Task;

         task body Interface_Task is
            Depth : Natural;
         begin
            Locking.Set_Interface;
            Locking.Lock;
            while not Commands.Stopping loop
               Step (Self);
            end loop;
            Locking.Drop (Depth);
         exception
            when Error : others =>
               Locking.Drop (Depth);
               Commands.Fail (Error);
         end Interface_Task;

         Command : Natural;
         Depth   : Natural;
      begin
         while not Self.Quit loop
            Commands.Take (null, Command);
            if Command /= 0 then
               Obey (Command);
            else
               Commands.Wait;
               if Commands.Failed then
                  Commands.Raise_Failure;
               end if;
            end if;
         end loop;
         Commands.Stop;
         Wake;
      exception
         when others =>
            Locking.Drop (Depth);
            Commands.Stop;
            Wake;
            raise;
      end;   --  waits for the interface task
      Locking.Clear_Interface;
      Commands.Clear;
      Self.Running := False;
      Self.Desk.Done;
      DoneVideo;
   exception
      when others =>
         Commands.Clear;
         Self.Running := False;
         Locking.Clear_Interface;
         DoneVideo;
         raise;
   end Run;

end App;
