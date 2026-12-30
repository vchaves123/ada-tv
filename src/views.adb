with Ada.Unchecked_Deallocation;
with Ada.Wide_Wide_Characters.Handling; use Ada.Wide_Wide_Characters.Handling;
with Locking;

package body Views is

   function ScreenPainter return TPainter is
     ((X0 => 0, Y0 => 0, Left => 0, Top => 0,
       Right => ScreenWidth, Bottom => ScreenHeight, Focused => True));

   procedure WriteChar (P : TPainter; X, Y : Integer; Ch : Wide_Wide_Character;
                        Fg, Bg : TColor) is
      SX : constant Integer := P.X0 + X;
      SY : constant Integer := P.Y0 + Y;
   begin
      if SX >= P.Left and then SX < P.Right
        and then SY >= P.Top and then SY < P.Bottom
      then
         PutChar (SX, SY, Ch, Fg, Bg);
      end if;
   end WriteChar;

   procedure WriteStr (P : TPainter; X, Y : Integer; Str : Wide_Wide_String;
                       Fg, Bg : TColor) is
   begin
      for I in Str'Range loop
         WriteChar (P, X + I - Str'First, Y, Str (I), Fg, Bg);
      end loop;
   end WriteStr;

   procedure FillRect (P : TPainter; X, Y, Width, Height : Integer;
                       Ch : Wide_Wide_Character; Fg, Bg : TColor) is
   begin
      for J in Y .. Y + Height - 1 loop
         for I in X .. X + Width - 1 loop
            WriteChar (P, I, J, Ch, Fg, Bg);
         end loop;
      end loop;
   end FillRect;

   procedure WriteCStr (P : TPainter; X, Y : Integer; Str : Wide_Wide_String;
                        Fg, Highlight, Bg : TColor) is
      Col  : Integer := X;
      High : Boolean := False;
   begin
      for C of Str loop
         if C = '~' then
            High := not High;
         else
            WriteChar (P, Col, Y, C, (if High then Highlight else Fg), Bg);
            Col := Col + 1;
         end if;
      end loop;
   end WriteCStr;

   function CStrLen (Str : Wide_Wide_String) return Natural is
      N : Natural := 0;
   begin
      for C of Str loop
         if C /= '~' then
            N := N + 1;
         end if;
      end loop;
      return N;
   end CStrLen;

   function IsHotKey (Str : Wide_Wide_String; CharCode : Wide_Wide_Character)
     return Boolean is
   begin
      for I in Str'First .. Str'Last - 1 loop
         if Str (I) = '~' then
            return To_Lower (Str (I + 1)) = To_Lower (CharCode);
         end if;
      end loop;
      return False;
   end IsHotKey;

   procedure DrawScrollBar (P : TPainter; X, Height, Position, Count : Integer)
   is
   begin
      FillRect (P, X, 0, 1, Height, '░', Blue, Cyan);
      WriteStr (P, X, 0, "▲", Blue, Cyan);
      WriteStr (P, X, Height - 1, "▼", Blue, Cyan);
      if Count > 1 and then Height > 2 then
         WriteStr (P, X, 1 + (Position - 1) * (Height - 3) / (Count - 1), "■",
                   Blue, Cyan);
      end if;
   end DrawScrollBar;

   function ScrollBarTarget (Y, Height, Position, Count : Integer)
     return Integer is
   begin
      if Y <= 0 then
         return Position - 1;
      elsif Y >= Height - 1 then
         return Position + 1;
      elsif Height > 3 and then Count > 1 then
         return 1 + (Y - 1) * (Count - 1) / (Height - 3);
      else
         return Position;
      end if;
   end ScrollBarTarget;

   procedure WheelScroll (Wheel, Height, Count : Integer;
                          Position, Top : in out Positive) is
      Lines : constant := 3;
   begin
      Top := Integer'Max
        (1, Integer'Min (Count - Height + 1, Top + Lines * Wheel));
      --  the cursor stays on screen
      Position := Integer'Max
        (Top, Integer'Min (Position, Integer'Min (Top + Height - 1, Count)));
   end WheelScroll;

   function Selectable (V : TView) return Boolean is
      pragma Unreferenced (V);
   begin
      return False;
   end Selectable;

   function Contains (V : TView'Class; X, Y : Integer) return Boolean is
     (X >= V.X and then X < V.X + V.Width
      and then Y >= V.Y and then Y < V.Y + V.Height);

   procedure Dispose (V : in out PView) is
      procedure Free is new Ada.Unchecked_Deallocation (TView'Class, PView);
   begin
      if V /= null then
         V.Done;
         Free (V);
      end if;
   end Dispose;

   overriding procedure Done (G : in out TGroup) is
   begin
      for F of G.Children loop
         Dispose (F);
      end loop;
      G.Children.Clear;
      G.Current := null;
      G.Capture := null;
   end Done;

   overriding function Selectable (G : TGroup) return Boolean is
   begin
      return (for some F of G.Children => F.Selectable);
   end Selectable;

   procedure Insert (G : in out TGroup'Class; Child : access TView'Class) is
      F : constant PView := PView (Child);
      Hold : Locking.Guard (Changes => True);
   begin
      G.Children.Append (F);
      if G.Current = null and then F.Selectable then
         G.Current := F;
      end if;
   end Insert;

   procedure Delete (G : in out TGroup'Class; Child : access TView'Class) is
      F : constant PView := PView (Child);
      Hold : Locking.Guard (Changes => False);
      I : ViewVectors.Extended_Index;
   begin
      I := G.Children.Find_Index (F);
      if I = ViewVectors.No_Index then
         return;
      end if;
      G.Children.Delete (I);
      Locking.Changed;
      if G.Capture = F then
         G.Capture := null;
      end if;
      if G.Current = F then
         G.Current := null;
         for Other of reverse G.Children loop
            if Other.Selectable then
               G.Current := Other;
               exit;
            end if;
         end loop;
      end if;
   end Delete;

   procedure SelectNext (G : in out TGroup'Class; Step : Integer) is
      N : constant Natural := Natural (G.Children.Length);
      I : Integer;
   begin
      if N = 0 then
         return;
      end if;
      I := (if G.Current = null then 0
            else G.Children.Find_Index (G.Current) - 1);
      for Attempt in 1 .. N loop
         I := (I + Step) mod N;
         declare
            F : constant PView := G.Children.Element (I + 1);
         begin
            if F.Selectable then
               G.Current := F;
               return;
            end if;
         end;
      end loop;
   end SelectNext;

   procedure DrawChild (G : TGroup'Class; P : TPainter; Child : PView) is
      Q : TPainter;
   begin
      Q.X0 := P.X0 + Child.X;
      Q.Y0 := P.Y0 + Child.Y;
      Q.Left   := Integer'Max (P.Left, Q.X0);
      Q.Top    := Integer'Max (P.Top, Q.Y0);
      Q.Right  := Integer'Min (P.Right, Q.X0 + Child.Width);
      Q.Bottom := Integer'Min (P.Bottom, Q.Y0 + Child.Height);
      Q.Focused := P.Focused and then G.Current = Child;
      Child.Draw (Q);
   end DrawChild;

   overriding procedure Draw (G : in out TGroup; P : TPainter) is
   begin
      for F of G.Children loop
         DrawChild (G, P, F);
      end loop;
   end Draw;

   --  Delivers a mouse event to the child, in the child's coordinates.
   procedure Forward (F : PView; E : in out TEvent) is
      DX : constant Integer := F.X;
      DY : constant Integer := F.Y;
   begin
      E.X := E.X - DX;
      E.Y := E.Y - DY;
      F.HandleEvent (E);
      E.X := E.X + DX;
      E.Y := E.Y + DY;
   end Forward;

   overriding procedure HandleEvent (G : in out TGroup; E : in out TEvent) is
   begin
      case E.What is
         when evMouseDown =>
            G.Capture := null;
            for F of reverse G.Children loop
               if Contains (F.all, E.X, E.Y) then
                  G.Capture := F;
                  exit;
               end if;
            end loop;
            if G.Capture /= null then
               if G.Capture.Selectable then
                  G.Current := G.Capture;
               end if;
               Forward (G.Capture, E);
            end if;

         when evMouseMove | evMouseUp =>
            if G.Capture /= null then
               declare
                  F : constant PView := G.Capture;
               begin
                  if E.What = evMouseUp then
                     G.Capture := null;
                  end if;
                  Forward (F, E);
               end;
            end if;

         when evMouseWheel =>
            --  goes to the view under the pointer, without moving the focus
            declare
               Target : PView;
            begin
               for F of reverse G.Children loop
                  if Contains (F.all, E.X, E.Y) then
                     Target := F;
                     exit;
                  end if;
               end loop;
               if Target /= null then
                  Forward (Target, E);
               end if;
            end;

         when evKeyDown =>
            if G.Current /= null then
               G.Current.HandleEvent (E);
            end if;
            if E.What = evKeyDown then
               if E.KeyCode in kbTab | kbShiftTab then
                  SelectNext (G, (if E.KeyCode = kbTab then 1 else -1));
                  E.What := evNothing;
               elsif E.Alt then
                  --  Alt+letter shortcut: offer it to the other children
                  for F of G.Children loop
                     if F /= G.Current then
                        F.HandleEvent (E);
                        if E.What /= evKeyDown then
                           if F.Selectable then
                              G.Current := F;
                           end if;
                           exit;
                        end if;
                     end if;
                  end loop;
               end if;
            end if;

         when others =>
            null;
      end case;
   end HandleEvent;

   --  TWindow --------------------------------------------------------------

   procedure SetTitle (W : in out TWindow'Class; Title : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      W.Title := To_Unbounded_Wide_Wide_String (Title);
   end SetTitle;

   function GetTitle (W : TWindow'Class) return Wide_Wide_String is
      Hold : Locking.Guard (Changes => False);
   begin
      return To_Wide_Wide_String (W.Title);
   end GetTitle;

   overriding procedure Draw (W : in out TWindow; P : TPainter) is
      T     : constant Wide_Wide_String :=
        " " & To_Wide_Wide_String (W.Title) & " ";
      Frame : constant TColor := (if P.Focused then White else DarkGray);
      Horz  : constant Wide_Wide_String := (if P.Focused then "═" else "─");
      Vert  : constant Wide_Wide_String := (if P.Focused then "║" else "│");
   begin
      FillRect (P, 0, 0, W.Width, W.Height, ' ', Black, LightGray);
      for I in 1 .. W.Width - 2 loop
         WriteStr (P, I, 0, Horz, Frame, LightGray);
         WriteStr (P, I, W.Height - 1, Horz, Frame, LightGray);
      end loop;
      for J in 1 .. W.Height - 2 loop
         WriteStr (P, 0, J, Vert, Frame, LightGray);
         WriteStr (P, W.Width - 1, J, Vert, Frame, LightGray);
      end loop;
      WriteStr (P, 0, 0, (if P.Focused then "╔" else "┌"), Frame, LightGray);
      WriteStr (P, W.Width - 1, 0, (if P.Focused then "╗" else "┐"),
                Frame, LightGray);
      WriteStr (P, 0, W.Height - 1, (if P.Focused then "╚" else "└"),
                Frame, LightGray);
      WriteStr (P, W.Width - 1, W.Height - 1, (if P.Focused then "╝" else "┘"),
                Frame, LightGray);
      WriteStr (P, 2, 0, "[■]", Frame, LightGray);
      WriteStr (P, Integer'Max (6, (W.Width - T'Length) / 2), 0, T,
                Frame, LightGray);
      Draw (TGroup (W), P);
   end Draw;

   overriding procedure HandleEvent (W : in out TWindow; E : in out TEvent) is
   begin
      if E.What = evMouseDown and then E.Y = 0 then
         if E.X in 2 .. 4 then
            E := (What => evCommand, Command => cmClose, others => <>);
         else
            W.Dragging := True;
            W.Grab_X := E.X;
            W.Grab_Y := E.Y;
            E.What := evNothing;
         end if;
      elsif W.Dragging and then E.What in evMouseMove | evMouseUp then
         W.X := W.X + E.X - W.Grab_X;
         W.Y := W.Y + E.Y - W.Grab_Y;
         W.Dragging := E.What /= evMouseUp;
         E.What := evNothing;
      else
         HandleEvent (TGroup (W), E);
      end if;
   end HandleEvent;

   --  a window can receive focus even without controls
   overriding function Selectable (W : TWindow) return Boolean is
      pragma Unreferenced (W);
   begin
      return True;
   end Selectable;

   function NewWindow (X, Y : Integer; Width, Height : Positive;
                       Title : Wide_Wide_String) return PWindow is
   begin
      return W : constant PWindow := new TWindow do
         W.X := X; W.Y := Y; W.Width := Width; W.Height := Height;
         W.Title := To_Unbounded_Wide_Wide_String (Title);
      end return;
   end NewWindow;

end Views;
