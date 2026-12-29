package body App is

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

   function NextEvent (Self : in out TApplication'Class) return TEvent is
   begin
      Redraw (Self);
      return E : TEvent := GetEvent do
         Dispatch (Self, E);
      end return;
   end NextEvent;

   function ExecView (Self : in out TApplication'Class;
                      D    : not null PDialog) return Natural is
      Previous : constant PDialog := Self.Modal;
      E        : TEvent;
   begin
      Insert (Self.DeskTop, D);
      Self.DeskTop.Current := PView (D);
      Self.Modal := D;
      loop
         E := NextEvent (Self);
         exit when E.What = evCommand
           and then E.Command in cmOK | cmCancel | cmClose;
      end loop;
      Self.Modal := Previous;
      Delete (Self.DeskTop, D);
      return E.Command;
   end ExecView;

   procedure Insert (Self : in out TApplication'Class; W : access TView'Class) is
   begin
      Insert (Self.DeskTop, W);
      Self.DeskTop.Current := PView (W);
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
      E : TEvent;
   begin
      InitVideo;
      Layout (Self);
      while not Self.Quit loop
         E := NextEvent (Self);
         if E.What = evCommand then
            case E.Command is
               when 0 => null;
               when cmQuit => Self.Quit := True;
               when cmClose =>
                  if Self.DeskTop.Current /= null then
                     declare
                        W : PView := Self.DeskTop.Current;
                     begin
                        Delete (Self.DeskTop, W);
                        Dispose (W);
                     end;
                  end if;
               when others => OnCommand (Self, E.Command);
            end case;
         end if;
      end loop;
      Self.DeskTop.Done;
      DoneVideo;
   exception
      when others =>
         DoneVideo;
         raise;
   end Run;

end App;
