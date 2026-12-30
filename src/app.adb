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
                 or else (Item.Command in cmOK | cmCancel | cmClose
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

   overriding procedure Draw (D : in out TDeskTop; P : TPainter) is
   begin
      FillRect (P, 0, 0, D.Width, D.Height, '░', LightGray, Blue);
      Draw (TGroup (D), P);
   end Draw;

   procedure MakeFirst (D : in out TDeskTop; F : PView) is
   begin
      D.Children.Delete (D.Children.Find_Index (F));
      D.Children.Append (F);
      D.Current := F;
   end MakeFirst;

   overriding procedure HandleEvent (D : in out TDeskTop; E : in out TEvent) is
   begin
      if E.What = evMouseDown then
         declare
            Target : PView;
         begin
            for F of reverse D.Children loop
               if Contains (F.all, E.X, E.Y) then
                  Target := F;
                  exit;
               end if;
            end loop;
            --  only reorder after the list has been traversed
            if Target /= null then
               MakeFirst (D, Target);
            end if;
         end;
      elsif E.What = evKeyDown and then E.KeyCode = kbF6
        and then not D.Children.Is_Empty
      then
         MakeFirst (D, D.Children.First_Element);
         E.What := evNothing;
         return;
      end if;
      HandleEvent (TGroup (D), E);
      --  the title never leaves the visible area
      for F of D.Children loop
         F.X := Integer'Max (6 - F.Width, Integer'Min (F.X, D.Width - 6));
         F.Y := Integer'Max (0, Integer'Min (F.Y, D.Height - 1));
      end loop;
   end HandleEvent;

   --  TApplication ---------------------------------------------------------

   procedure Layout (Self : in out TApplication'Class) is
   begin
      Self.MenuBar.Width := ScreenWidth;
      Self.MenuBar.Height := 1;
      Self.DeskTop.X := 0;
      Self.DeskTop.Y := 1;
      Self.DeskTop.Width := ScreenWidth;
      Self.DeskTop.Height := Integer'Max (0, ScreenHeight - 2);
      Self.StatusLine.Y := ScreenHeight - 1;
      Self.StatusLine.Width := ScreenWidth;
      Self.StatusLine.Height := 1;
   end Layout;

   procedure Redraw (Self : in out TApplication'Class) is
      Base : constant TPainter := ScreenPainter;
      P    : TPainter := Base;
   begin
      P.Y0 := 1;
      P.Top := 1;
      P.Bottom := ScreenHeight - 1;
      Self.DeskTop.Draw (P);
      P := Base;
      P.Y0 := Self.StatusLine.Y;
      Self.StatusLine.Draw (P);
      Self.MenuBar.Draw (Base);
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
            E.Y := E.Y - Self.DeskTop.Y;
            --  clicks outside the dialog are ignored
            if E.What in evMouseDown | evMouseWheel
              and then not Contains (Self.Modal.all, E.X, E.Y)
            then
               return;
            end if;
            E.X := E.X - Self.Modal.X;
            E.Y := E.Y - Self.Modal.Y;
         end if;
         Self.Modal.HandleEvent (E);
         Self.Modal.Y := Integer'Max
           (0, Integer'Min (Self.Modal.Y, Self.DeskTop.Height - 1));
         Self.Modal.X := Integer'Max
           (6 - Self.Modal.Width,
            Integer'Min (Self.Modal.X, Self.DeskTop.Width - 6));
         return;
      end if;

      if Self.MenuBar.Opened > 0 or else (Mouse and then E.Y = 0)
        or else (E.What = evKeyDown
                 and then (E.Alt or else E.KeyCode = kbF10))
      then
         Self.MenuBar.HandleEvent (E);
      end if;
      if (E.What = evMouseDown and then E.Y = Self.StatusLine.Y)
        or else E.What = evKeyDown
      then
         Self.StatusLine.HandleEvent (E);
      end if;
      if E.What = evKeyDown or else Mouse then
         if Mouse then
            E.Y := E.Y - Self.DeskTop.Y;
         end if;
         Self.DeskTop.HandleEvent (E);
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
         if E.What = evCommand and then E.Command /= 0 then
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
      Insert (Self.DeskTop, D);
      Self.DeskTop.Current := PView (D);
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
      Delete (Self.DeskTop, D);
      Self.Unlock;
      return Command;
   end ExecView;

   procedure Insert (Self : in out TApplication'Class; W : access TView'Class) is
   begin
      Self.Lock;
      Insert (Self.DeskTop, W);
      Self.DeskTop.Current := PView (W);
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
            when cmClose =>
               Self.Lock;
               if Self.DeskTop.Current /= null then
                  declare
                     W : PView := Self.DeskTop.Current;
                  begin
                     Delete (Self.DeskTop, W);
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
      Self.DeskTop.Done;
      DoneVideo;
   exception
      when others =>
         Locking.Clear_Interface;
         DoneVideo;
         raise;
   end Run;

end App;
