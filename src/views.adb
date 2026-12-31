with Ada.Containers.Ordered_Sets;
with Ada.Unchecked_Deallocation;
with Ada.Wide_Wide_Characters.Handling; use Ada.Wide_Wide_Characters.Handling;
with Locking;

package body Views is

   package Command_Sets is new Ada.Containers.Ordered_Sets (Natural);
   Disabled : Command_Sets.Set;

   function LinkedView (V : TView) return PView is
      pragma Unreferenced (V);
   begin
      return null;
   end LinkedView;

   procedure EnableCommand (Command : Natural) is
      Hold : Locking.Guard (Changes => True);
   begin
      Disabled.Exclude (Command);
   end EnableCommand;

   procedure DisableCommand (Command : Natural) is
      Hold : Locking.Guard (Changes => True);
   begin
      if Command /= 0 then
         Disabled.Include (Command);
      end if;
   end DisableCommand;

   function CommandEnabled (Command : Natural) return Boolean is
      Hold : Locking.Guard (Changes => False);
   begin
      return not Disabled.Contains (Command);
   end CommandEnabled;

   function ScreenX (V : TView'Class) return Integer is (V.Seen_X);
   function ScreenY (V : TView'Class) return Integer is (V.Seen_Y);
   function HelpCtx (V : TView'Class) return Natural is (V.Topic);

   procedure SetHelpCtx (V : in out TView'Class; Topic : Natural) is
      Hold : Locking.Guard (Changes => False);
   begin
      V.Topic := Topic;
   end SetHelpCtx;

   function IsZoomed (W : TWindow'Class) return Boolean is (W.Zoomed);

   function Number (W : TWindow'Class) return Natural is (W.Num);

   procedure SetNumber (W : in out TWindow'Class; Number : Natural) is
      Hold : Locking.Guard (Changes => False);
   begin
      W.Num := Number;
   end SetNumber;

   function ClassicPalette return TPalette is
      Result : TPalette;
   begin
      for Fg in TColor loop
         for Bg in TColor loop
            Result (Fg, Bg) := (Fg, Bg);
         end loop;
      end loop;
      Result (ShadowColor, LightGray) := (Black, LightGray);
      Result (FillColor, Green) := (White, Green);
      Result (FillColor, Blue) := (White, Blue);
      return Result;
   end ClassicPalette;

   Palette_In_Use : TPalette := ClassicPalette;

   function GetPalette return TPalette is
      Hold : Locking.Guard (Changes => False);
   begin
      return Palette_In_Use;
   end GetPalette;

   procedure SetPalette (Palette : TPalette) is
      Hold : Locking.Guard (Changes => True);
   begin
      Palette_In_Use := Palette;
   end SetPalette;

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
         PutChar (SX, SY, Ch,
                  Palette_In_Use (Fg, Bg).Fg, Palette_In_Use (Fg, Bg).Bg);
      end if;
   end WriteChar;

   procedure PlaceCursor (P : TPainter; X, Y : Integer) is
      SX : constant Integer := P.X0 + X;
      SY : constant Integer := P.Y0 + Y;
   begin
      if SX >= P.Left and then SX < P.Right
        and then SY >= P.Top and then SY < P.Bottom
      then
         SetCursor (SX, SY);
      end if;
   end PlaceCursor;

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

   function X (V : TView'Class) return Integer is (V.Left);
   function Y (V : TView'Class) return Integer is (V.Top);
   function Width (V : TView'Class) return Natural is (V.Size_X);
   function Height (V : TView'Class) return Natural is (V.Size_Y);
   function GrowMode (V : TView'Class) return TGrowMode is (V.Grow);

   procedure SetGrowMode (V : in out TView'Class; Mode : TGrowMode) is
      Hold : Locking.Guard (Changes => False);
   begin
      V.Grow := Mode;
   end SetGrowMode;

   procedure SetBounds (V : in out TView'Class; X, Y : Integer;
                        Width, Height : Natural) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Left := X;
      V.Top := Y;
      V.Size_X := Width;
      V.Size_Y := Height;
   end SetBounds;

   procedure MoveTo (V : in out TView'Class; X, Y : Integer) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Left := X;
      V.Top := Y;
   end MoveTo;

   function ChildCount (G : TGroup'Class) return Natural is
     (Natural (G.Kids.Length));

   function Child (G : TGroup'Class; Index : Positive) return PView is
     (G.Kids.Element (Index));

   function Current (G : TGroup'Class) return PView is (G.Focus_View);

   procedure SetCurrent (G : in out TGroup'Class; Child : access TView'Class)
   is
      Hold : Locking.Guard (Changes => True);
   begin
      G.Focus_View := PView (Child);
   end SetCurrent;

   procedure MakeFirst (G : in out TGroup'Class; Child : access TView'Class) is
      F : constant PView := PView (Child);
      Hold : Locking.Guard (Changes => True);
      I : constant ViewVectors.Extended_Index := G.Kids.Find_Index (F);
   begin
      if I /= ViewVectors.No_Index then
         G.Kids.Delete (I);
         G.Kids.Append (F);
         G.Focus_View := F;
      end if;
   end MakeFirst;

   function HasFlag (W : TWindow'Class; Flag : TWindowFlag) return Boolean is
     (W.Allowed (Flag));

   function Selectable (V : TView) return Boolean is
      pragma Unreferenced (V);
   begin
      return False;
   end Selectable;

   function Contains (V : TView'Class; X, Y : Integer) return Boolean is
     (X >= V.Left and then X < V.Left + V.Size_X
      and then Y >= V.Top and then Y < V.Top + V.Size_Y);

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
      for F of G.Kids loop
         Dispose (F);
      end loop;
      G.Kids.Clear;
      G.Focus_View := null;
      G.Capture := null;
   end Done;

   overriding function Selectable (G : TGroup) return Boolean is
   begin
      return (for some F of G.Kids => F.Selectable);
   end Selectable;

   procedure Insert (G : in out TGroup'Class; Child : access TView'Class) is
      F : constant PView := PView (Child);
      Hold : Locking.Guard (Changes => True);
   begin
      G.Kids.Append (F);
      if G.Focus_View = null and then F.Selectable then
         G.Focus_View := F;
      end if;
   end Insert;

   procedure Delete (G : in out TGroup'Class; Child : access TView'Class) is
      F : constant PView := PView (Child);
      Hold : Locking.Guard (Changes => False);
      I : ViewVectors.Extended_Index;
   begin
      I := G.Kids.Find_Index (F);
      if I = ViewVectors.No_Index then
         return;
      end if;
      G.Kids.Delete (I);
      Locking.Changed;
      if G.Capture = F then
         G.Capture := null;
      end if;
      if G.Focus_View = F then
         G.Focus_View := null;
         for Other of reverse G.Kids loop
            if Other.Selectable then
               G.Focus_View := Other;
               exit;
            end if;
         end loop;
      end if;
   end Delete;

   procedure SelectNext (G : in out TGroup'Class; Step : Integer) is
      N : constant Natural := Natural (G.Kids.Length);
      I : Integer;
   begin
      if N = 0 then
         return;
      end if;
      I := (if G.Focus_View = null then 0
            else G.Kids.Find_Index (G.Focus_View) - 1);
      for Attempt in 1 .. N loop
         I := (I + Step) mod N;
         declare
            F : constant PView := G.Kids.Element (I + 1);
         begin
            if F.Selectable then
               G.Focus_View := F;
               return;
            end if;
         end;
      end loop;
   end SelectNext;

   procedure DrawChild (G : TGroup'Class; P : TPainter; Child : PView) is
      Q : TPainter;
   begin
      Q.X0 := P.X0 + Child.Left;
      Q.Y0 := P.Y0 + Child.Top;
      Q.Left   := Integer'Max (P.Left, Q.X0);
      Q.Top    := Integer'Max (P.Top, Q.Y0);
      Q.Right  := Integer'Min (P.Right, Q.X0 + Child.Size_X);
      Q.Bottom := Integer'Min (P.Bottom, Q.Y0 + Child.Size_Y);
      Q.Focused := P.Focused and then G.Focus_View /= null
        and then (G.Focus_View = Child
                  or else G.Focus_View = Child.LinkedView);
      Child.Seen_X := Q.X0;
      Child.Seen_Y := Q.Y0;
      Child.Draw (Q);
   end DrawChild;

   overriding procedure Draw (G : in out TGroup; P : TPainter) is
   begin
      for F of G.Kids loop
         G.DrawChild (P, F);
      end loop;
   end Draw;

   --  Delivers a mouse event to the child, in the child's coordinates.
   procedure Forward (F : PView; E : in out TEvent) is
      DX : constant Integer := F.Left;
      DY : constant Integer := F.Top;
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
            for F of reverse G.Kids loop
               if F.Contains (E.X, E.Y) then
                  G.Capture := F;
                  exit;
               end if;
            end loop;
            if G.Capture /= null then
               if G.Capture.LinkedView /= null then
                  G.Focus_View := G.Capture.LinkedView;
               elsif G.Capture.Selectable then
                  G.Focus_View := G.Capture;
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
               for F of reverse G.Kids loop
                  if F.Contains (E.X, E.Y) then
                     Target := F;
                     exit;
                  end if;
               end loop;
               if Target /= null then
                  Forward (Target, E);
               end if;
            end;

         when evKeyDown =>
            if G.Focus_View /= null then
               G.Focus_View.HandleEvent (E);
            end if;
            if E.What = evKeyDown then
               if E.KeyCode in kbTab | kbShiftTab then
                  G.SelectNext ((if E.KeyCode = kbTab then 1 else -1));
                  E.What := evNothing;
               elsif E.Alt then
                  --  Alt+letter shortcut: offer it to the other children
                  for F of G.Kids loop
                     if F /= G.Focus_View then
                        F.HandleEvent (E);
                        if E.What /= evKeyDown then
                           if F.LinkedView /= null then
                              G.Focus_View := F.LinkedView;
                           elsif F.Selectable then
                              G.Focus_View := F;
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
      W.Caption := To_Unbounded_Wide_Wide_String (Title);
   end SetTitle;

   procedure SetFlags (W : in out TWindow'Class; Flags : TWindowFlags) is
      Hold : Locking.Guard (Changes => True);
   begin
      W.Allowed := Flags;
      W.Dragging := W.Dragging and then Flags (wfMove);
      W.Mode := wmNone;
   end SetFlags;

   --  Smallest size of a window.
   Min_Width  : constant := 16;
   Min_Height : constant := 6;

   procedure Locate (W : in out TWindow'Class; X, Y, Width, Height : Integer) is
      Hold  : Locking.Guard (Changes => True);
      Min_W : Integer := Min_Width;
      Min_H : Integer := Min_Height;
   begin
      --  a child that stretches keeps at least one cell, so it can come back
      for F of W.Kids loop
         if F.Grow (gfGrowHiX) and not F.Grow (gfGrowLoX) then
            Min_W := Integer'Max (Min_W, W.Size_X - F.Size_X + 1);
         end if;
         if F.Grow (gfGrowHiY) and not F.Grow (gfGrowLoY) then
            Min_H := Integer'Max (Min_H, W.Size_Y - F.Size_Y + 1);
         end if;
      end loop;
      declare
         New_W : constant Integer := Integer'Max (Width, Min_W);
         New_H : constant Integer := Integer'Max (Height, Min_H);
         DX    : constant Integer := New_W - W.Size_X;
         DY    : constant Integer := New_H - W.Size_Y;

         function Step (On : Boolean; Delta_Size : Integer) return Integer is
           (if On then Delta_Size else 0);
      begin
         for F of W.Kids loop
            declare
               G : constant TGrowMode := F.Grow;
            begin
               F.Left := F.Left + Step (G (gfGrowLoX), DX);
               F.Top := F.Top + Step (G (gfGrowLoY), DY);
               F.Size_X := Integer'Max
                 (0, F.Size_X + Step (G (gfGrowHiX), DX)
                     - Step (G (gfGrowLoX), DX));
               F.Size_Y := Integer'Max
                 (0, F.Size_Y + Step (G (gfGrowHiY), DY)
                     - Step (G (gfGrowLoY), DY));
            end;
         end loop;
         W.Left := X;
         W.Top := Y;
         W.Size_X := New_W;
         W.Size_Y := New_H;
      end;
   end Locate;

   procedure Zoom (W : in out TWindow'Class; Width, Height : Natural) is
      Hold : Locking.Guard (Changes => True);
   begin
      if not W.Allowed (wfZoom) then
         return;
      end if;
      W.Mode := wmNone;
      if W.Zoomed then
         W.Locate (W.Restore.X, W.Restore.Y,
                   W.Restore.Width, W.Restore.Height);
      else
         W.Restore := (W.Left, W.Top, W.Size_X, W.Size_Y);
         W.Locate (0, 0, Width, Height);
      end if;
      W.Zoomed := not W.Zoomed;
   end Zoom;

   procedure StartResize (W : in out TWindow'Class; Width, Height : Natural) is
      Hold : Locking.Guard (Changes => True);
   begin
      if W.Allowed (wfMove) or W.Allowed (wfGrow) then
         W.Mode := (if W.Allowed (wfMove) then wmMove else wmSize);
         W.Start := (W.Left, W.Top, W.Size_X, W.Size_Y);
         W.Limit_Width := Width;
         W.Limit_Height := Height;
      end if;
   end StartResize;

   procedure EndResize (W : in out TWindow'Class; Keep : Boolean := True) is
      Hold : Locking.Guard (Changes => True);
   begin
      if W.Mode = wmNone then
         return;
      end if;
      W.Mode := wmNone;
      if not Keep then
         W.Locate (W.Start.X, W.Start.Y, W.Start.Width, W.Start.Height);
      elsif TBounds'(W.Left, W.Top, W.Size_X, W.Size_Y)
        /= W.Start
      then
         W.Zoomed := False;
      end if;
   end EndResize;

   --  A key while the window is moved or resized with the keyboard.
   procedure Resize_Key (W : in out TWindow'Class; E : TEvent) is
      DX : constant Integer :=
        (case E.KeyCode is
           when kbLeft => -1, when kbRight => 1, when others => 0);
      DY : constant Integer :=
        (case E.KeyCode is when kbUp => -1, when kbDown => 1, when others => 0);
   begin
      case E.KeyCode is
         when kbEnter => W.EndResize;
         when kbEsc   => W.EndResize (Keep => False);
         when kbTab =>
            if W.Allowed (wfMove) and W.Allowed (wfGrow) then
               W.Mode := (if W.Mode = wmMove then wmSize else wmMove);
            end if;
         when kbLeft | kbRight | kbUp | kbDown =>
            if W.Mode = wmMove then
               W.Left := W.Left + DX;
               W.Top := W.Top + DY;
            else
               W.Locate (W.Left, W.Top,
                         Integer'Min (W.Size_X + DX, W.Limit_Width),
                         Integer'Min (W.Size_Y + DY, W.Limit_Height));
            end if;
         when others => null;
      end case;
   end Resize_Key;

   function GetTitle (W : TWindow'Class) return Wide_Wide_String is
      Hold : Locking.Guard (Changes => False);
   begin
      return To_Wide_Wide_String (W.Caption);
   end GetTitle;

   overriding procedure Draw (W : in out TWindow; P : TPainter) is
      T     : constant Wide_Wide_String :=
        " " & To_Wide_Wide_String (W.Caption) & " ";
      Frame : constant TColor :=
        (if W.Mode /= wmNone then LightGreen
         elsif P.Focused then White else DarkGray);
      Horz  : constant Wide_Wide_String := (if P.Focused then "═" else "─");
      Vert  : constant Wide_Wide_String := (if P.Focused then "║" else "│");
   begin
      FillRect (P, 0, 0, W.Size_X, W.Size_Y, ' ', Black, LightGray);
      for I in 1 .. W.Size_X - 2 loop
         WriteStr (P, I, 0, Horz, Frame, LightGray);
         WriteStr (P, I, W.Size_Y - 1, Horz, Frame, LightGray);
      end loop;
      for J in 1 .. W.Size_Y - 2 loop
         WriteStr (P, 0, J, Vert, Frame, LightGray);
         WriteStr (P, W.Size_X - 1, J, Vert, Frame, LightGray);
      end loop;
      WriteStr (P, 0, 0, (if P.Focused then "╔" else "┌"), Frame, LightGray);
      WriteStr (P, W.Size_X - 1, 0, (if P.Focused then "╗" else "┐"),
                Frame, LightGray);
      WriteStr (P, 0, W.Size_Y - 1, (if P.Focused then "╚" else "└"),
                Frame, LightGray);
      WriteStr (P, W.Size_X - 1, W.Size_Y - 1, (if P.Focused then "╝" else "┘"),
                Frame, LightGray);
      if W.Allowed (wfClose) then
         WriteStr (P, 2, 0, "[■]", Frame, LightGray);
      end if;
      WriteStr (P, Integer'Max (6, (W.Size_X - T'Length) / 2), 0, T,
                Frame, LightGray);
      if W.Allowed (wfZoom) then
         WriteStr (P, W.Size_X - 5, 0, (if W.Zoomed then "[▼]" else "[▲]"),
                   Frame, LightGray);
      end if;
      if W.Num in 1 .. 9 and then W.Size_X >= 20 then
         WriteStr (P, W.Size_X - (if W.Allowed (wfZoom) then 7 else 4), 0,
                   (1 => Wide_Wide_Character'Val
                      (Wide_Wide_Character'Pos ('0') + W.Num)),
                   Frame, LightGray);
      end if;
      if W.Allowed (wfGrow) and then P.Focused then
         WriteStr (P, W.Size_X - 2, W.Size_Y - 1, "─┘", Frame, LightGray);
      end if;
      if W.Mode /= wmNone then
         declare
            Both : constant Boolean :=
              W.Allowed (wfMove) and W.Allowed (wfGrow);
            Name : constant Wide_Wide_String :=
              (if not Both then ""
               elsif W.Mode = wmMove then " Move (Tab) "
               else " Size (Tab) ");
            Keys : constant Wide_Wide_String := " Enter: keep  Esc: undo ";
         begin
            --  a narrow window has room for one of the two only
            WriteStr (P, 2, W.Size_Y - 1,
                      (if Name'Length + Keys'Length <= W.Size_X - 4
                       then Name & Keys
                       elsif Both then Name else " Enter/Esc "),
                      Black, LightGreen);
         end;
      end if;
      --  what does not fit after shrinking must not cover the frame
      declare
         Inside : TPainter := P;
      begin
         Inside.Right := Integer'Min (P.Right, P.X0 + W.Size_X - 1);
         Inside.Bottom := Integer'Min (P.Bottom, P.Y0 + W.Size_Y - 1);
         TGroup (W).Draw (Inside);
      end;
   end Draw;

   overriding procedure HandleEvent (W : in out TWindow; E : in out TEvent) is
   begin
      if E.What = evKeyDown and then W.Mode /= wmNone then
         Resize_Key (W, E);
         E.What := evNothing;
      elsif E.What = evMouseDown and then W.Allowed (wfGrow)
        and then E.Y = W.Size_Y - 1 and then E.X >= W.Size_X - 2
      then
         W.EndResize;
         W.Mode := wmSize;
         W.Start := (W.Left, W.Top, W.Size_X, W.Size_Y);
         E.What := evNothing;
      elsif W.Mode = wmSize and then E.What in evMouseMove | evMouseUp then
         W.Locate (W.Left, W.Top, E.X + 1, E.Y + 1);
         if E.What = evMouseUp then
            W.EndResize;
         end if;
         E.What := evNothing;
      elsif E.What = evMouseDown and then E.Y = 0 then
         if W.Allowed (wfClose) and then E.X in 2 .. 4 then
            E := (What => evCommand, Command => cmClose, others => <>);
         elsif W.Allowed (wfZoom)
           and then E.X in W.Size_X - 5 .. W.Size_X - 3
         then
            E := (What => evCommand, Command => cmZoom, others => <>);
         else
            if W.Allowed (wfMove) then
               W.Dragging := True;
               W.Grab_X := E.X;
               W.Grab_Y := E.Y;
            end if;
            E.What := evNothing;
         end if;
      elsif W.Dragging and then E.What in evMouseMove | evMouseUp then
         if E.X /= W.Grab_X or E.Y /= W.Grab_Y then
            W.Zoomed := False;
         end if;
         W.Left := W.Left + E.X - W.Grab_X;
         W.Top := W.Top + E.Y - W.Grab_Y;
         W.Dragging := E.What /= evMouseUp;
         E.What := evNothing;
      else
         TGroup (W).HandleEvent (E);
         --  what the controls did not use
         if E.What = evKeyDown and then not E.Alt then
            if E.KeyCode = kbF5 and then W.Allowed (wfZoom) then
               E := (What => evCommand, Command => cmZoom, others => <>);
            elsif E.KeyCode = kbF8
              and then (W.Allowed (wfMove) or W.Allowed (wfGrow))
            then
               E := (What => evCommand, Command => cmResize, others => <>);
            end if;
         end if;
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
         W.Left := X; W.Top := Y; W.Size_X := Width; W.Size_Y := Height;
         W.Caption := To_Unbounded_Wide_Wide_String (Title);
      end return;
   end NewWindow;

end Views;
