with Ada.Containers.Vectors;
with Ada.Exceptions;          use Ada.Exceptions;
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

      procedure Reset is
      begin
         Queue.Clear;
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
      FillRect (P, 0, 0, D.Width, D.Height, '░', LightGray, Blue);
      TGroup (D).Draw (P);
   end Draw;

   overriding procedure HandleEvent (D : in out TDeskTop; E : in out TEvent) is
      --  leaving a window ends its move or resize
      procedure Leave is
      begin
         if D.Current /= null and then D.Current.all in TWindow'Class then
            TWindow'Class (D.Current.all).EndResize;
         end if;
      end Leave;
   begin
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
      Self.Desk.SetBounds (0, 1, ScreenWidth,
                           Integer'Max (0, ScreenHeight - 2));
      Self.Status.SetBounds (0, ScreenHeight - 1, ScreenWidth, 1);
   end Layout;

   --  cmZoom and cmResize, for the dialog or the current window.
   procedure Window_Command (Self    : in out TApplication'Class;
                             Command : Natural) is
      V : constant PView :=
        (if Self.Modal /= null then PView (Self.Modal)
         else Self.Desk.Current);
   begin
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
      P.Y0 := 1;
      P.Top := 1;
      P.Bottom := ScreenHeight - 1;
      Self.Desk.Draw (P);
      P := Base;
      P.Y0 := Self.Status.Y;
      Self.Status.Draw (P);
      Self.Bar.Draw (Base);
      UpdateScreen;
   end Redraw;

   --  Takes the event to whoever must handle it; it may come back as a command.
   procedure Dispatch (Self : in out TApplication'Class; E : in out TEvent) is
      Mouse : constant Boolean :=
        E.What in evMouseDown | evMouseMove | evMouseUp | evMouseWheel;
   begin
      if E.What = evResize then
         Layout (Self);
         return;
      end if;

      if Self.Modal /= null then
         if Mouse then
            E.Y := E.Y - Self.Desk.Y;
            --  clicks outside the dialog are ignored
            if E.What in evMouseDown | evMouseWheel
              and then not Self.Modal.Contains (E.X, E.Y)
            then
               return;
            end if;
            E.X := E.X - Self.Modal.X;
            E.Y := E.Y - Self.Modal.Y;
         end if;
         Self.Modal.HandleEvent (E);
         Self.Modal.MoveTo
           (Integer'Max (6 - Self.Modal.Width,
                         Integer'Min (Self.Modal.X, Self.Desk.Width - 6)),
            Integer'Max (0, Integer'Min (Self.Modal.Y, Self.Desk.Height - 1)));
         return;
      end if;

      if Self.Bar.IsOpen or else (Mouse and then E.Y = 0)
        or else (E.What = evKeyDown
                 and then (E.Alt or else E.KeyCode = kbF10))
      then
         Self.Bar.HandleEvent (E);
      end if;
      if (E.What = evMouseDown and then E.Y = Self.Status.Y)
        or else E.What = evKeyDown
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
         if E.What = evCommand and then E.Command in cmZoom | cmResize then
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
         exit when Command /= 0;
         if In_Interface then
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
            when cmZoom | cmResize =>        --  sent with PostCommand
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
      Self.Desk.Done;
      DoneVideo;
   exception
      when others =>
         Locking.Clear_Interface;
         DoneVideo;
         raise;
   end Run;

end App;
