with Ada.Wide_Wide_Characters.Handling; use Ada.Wide_Wide_Characters.Handling;

with Locking;

package body Menus is

   function Name (M : TMenuBar; I : Positive) return Wide_Wide_String is
     (To_Wide_Wide_String (M.SubMenus (I).Name));

   function Column (M : TMenuBar; I : Positive) return Natural is
      C : Natural := 1;
   begin
      for J in 1 .. I - 1 loop
         C := C + CStrLen (Name (M, J)) + 2;
      end loop;
      return C;
   end Column;

   --  Open menus are levels: 1 is the one under the bar, the next ones are
   --  submenus, and Cursors has one entry for each.

   function Depth (M : TMenuBar) return Natural is
     (Natural (M.Cursors.Length));

   --  Entries are copied out with Element: indexing a temporary list trips the
   --  tampering checks of the containers.
   function Items_At (M : TMenuBar; Level : Positive)
     return MenuItemVectors.Vector is
   begin
      if Level = 1 then
         return M.SubMenus.Element (M.Opened).Items;
      end if;
      declare
         Parent : constant TMenuItem :=
           Items_At (M, Level - 1).Element (M.Cursors.Element (Level - 1));
      begin
         return M.Nested.Element (Parent.Child).Items;
      end;
   end Items_At;

   function Count (M : TMenuBar; Level : Positive) return Natural is
     (Natural (Items_At (M, Level).Length));

   --  A separator is an entry without a name.
   function Is_Separator (Item : TMenuItem) return Boolean is
     (Length (Item.Name) = 0);

   --  Entry under the cursor of a level that is not empty.
   function Current (M : TMenuBar; Level : Positive) return TMenuItem is
     (Items_At (M, Level).Element (M.Cursors.Element (Level)));

   --  Moves the cursor of the deepest menu up (-1) or down (1), skipping the
   --  separators and wrapping around.
   procedure MoveItem (M : in out TMenuBar; Step : Integer) is
      Level : constant Positive := Depth (M);
      Items : constant MenuItemVectors.Vector := Items_At (M, Level);
      N     : constant Natural := Natural (Items.Length);
      I     : Integer := M.Cursors (Level);
   begin
      for Attempt in 1 .. N loop
         I := (I - 1 + Step) mod N + 1;
         if not Is_Separator (Items.Element (I)) then
            M.Cursors.Replace_Element (Level, I);
            return;
         end if;
      end loop;
   end MoveItem;

   --  Opens one more level, with the cursor on its first entry.
   procedure Push (M : in out TMenuBar) is
   begin
      M.Cursors.Append (1);
      if Count (M, Depth (M)) > 0
        and then Is_Separator (Current (M, Depth (M)))
      then
         MoveItem (M, 1);
      end if;
   end Push;

   --  Closes the levels below Level.
   procedure Truncate (M : in out TMenuBar; Level : Natural) is
   begin
      while Depth (M) > Level loop
         M.Cursors.Delete_Last;
      end loop;
   end Truncate;

   --  True if the entry opens a submenu that has something in it.
   function Has_Child (M : TMenuBar; Item : TMenuItem) return Boolean is
     (Item.Child > 0 and then not M.Nested (Item.Child).Items.Is_Empty);

   function MenuWidth (M : TMenuBar; Level : Positive) return Positive is
      W     : Positive := 12;
      Arrow : Natural := 0;     --  room for the submenu mark
   begin
      for I of Items_At (M, Level) loop
         W := Positive'Max (W, CStrLen (To_Wide_Wide_String (I.Name)) + 4);
         if I.Child > 0 then
            Arrow := 2;
         end if;
      end loop;
      return W + Arrow;
   end MenuWidth;

   --  Top left corner of the box of a level.  A submenu opens to the right of
   --  its parent, or to the left when there is no room.
   procedure Corner (M : TMenuBar; Level : Positive; X, Y : out Natural) is
   begin
      X := Column (M, M.Opened);
      Y := 1;
      for L in 2 .. Level loop
         declare
            W      : constant Positive := MenuWidth (M, L);
            Parent : constant Positive := MenuWidth (M, L - 1);
            Right  : constant Natural := X + Parent;
         begin
            X := (if Right + W <= M.Width then Right
                  else Integer'Max (0, X - W));
            --  the first entry lines up with the parent entry
            Y := Integer'Max
              (1, Integer'Min (Y + M.Cursors (L - 1) - 1,
                               ScreenHeight - Count (M, L) - 2));
         end;
      end loop;
   end Corner;

   procedure DrawBox (M : TMenuBar; P : TPainter; Level : Positive) is
      Items : constant MenuItemVectors.Vector := Items_At (M, Level);
      N     : constant Natural := Natural (Items.Length);
      W     : constant Positive := MenuWidth (M, Level);
      X, Y  : Natural;
   begin
      Corner (M, Level, X, Y);
      FillRect (P, X, Y, W, N + 2, ' ', Black, LightGray);
      WriteStr (P, X, Y, "┌" & (1 .. W - 2 => '─') & "┐", Black, LightGray);
      WriteStr (P, X, Y + N + 1, "└" & (1 .. W - 2 => '─') & "┘",
                Black, LightGray);
      for I in 1 .. N loop
         declare
            Row : constant Natural := Y + I;
            Bg  : constant TColor :=
              (if I = M.Cursors (Level) then Green else LightGray);
            Off : constant Boolean :=
              Items.Element (I).Child = 0
              and then not CommandEnabled (Items.Element (I).Command);
         begin
            if Is_Separator (Items.Element (I)) then
               WriteStr (P, X, Row, "├" & (1 .. W - 2 => '─') & "┤",
                         Black, LightGray);
            else
               WriteStr (P, X, Row, "│", Black, LightGray);
               FillRect (P, X + 1, Row, W - 2, 1, ' ', Black, Bg);
               WriteCStr (P, X + 2, Row,
                          To_Wide_Wide_String (Items (I).Name),
                          (if Off then DarkGray else Black),
                          (if Off then DarkGray else Red), Bg);
               if Items (I).Child > 0 then
                  WriteStr (P, X + W - 3, Row, "►", Black, Bg);
               end if;
               WriteStr (P, X + W - 1, Row, "│", Black, LightGray);
            end if;
         end;
      end loop;
   end DrawBox;

   function IsOpen (M : TMenuBar'Class) return Boolean is (M.Opened > 0);

   overriding procedure Draw (M : in out TMenuBar; P : TPainter) is
   begin
      FillRect (P, 0, 0, M.Width, 1, ' ', Black, LightGray);
      for I in 1 .. Natural (M.SubMenus.Length) loop
         declare
            Bg : constant TColor := (if I = M.Opened then Green else LightGray);
         begin
            WriteCStr (P, Column (M, I), 0, " " & Name (M, I) & " ",
                       Black, Red, Bg);
         end;
      end loop;
      if M.Opened > 0 then
         for Level in 1 .. Depth (M) loop
            DrawBox (M, P, Level);
         end loop;
      end if;
   end Draw;

   procedure OpenMenu (M : in out TMenuBar; I : Positive) is
   begin
      M.Opened := I;
      M.Cursors.Clear;
      Push (M);
   end OpenMenu;

   procedure CloseMenu (M : in out TMenuBar) is
   begin
      M.Opened := 0;
      M.Cursors.Clear;
   end CloseMenu;

   --  Enter, a click or a letter on the current entry of the deepest menu:
   --  opens its submenu or sends its command.
   procedure Choose (M : in out TMenuBar; E : in out TEvent) is
   begin
      E.What := evNothing;
      if Count (M, Depth (M)) = 0 then
         return;
      end if;
      declare
         Item : constant TMenuItem := Current (M, Depth (M));
      begin
         if Has_Child (M, Item) then
            Push (M);
         elsif Item.Child = 0 and then not Is_Separator (Item)
           and then CommandEnabled (Item.Command)
         then
            CloseMenu (M);
            E := (What => evCommand, Command => Item.Command, others => <>);
         end if;
      end;
   end Choose;

   --  Mouse on the open menus, below the bar.
   procedure MouseInMenus (M : in out TMenuBar; E : in out TEvent) is
      X, Y : Natural;
   begin
      --  the deepest box is on top
      for Level in reverse 1 .. Depth (M) loop
         Corner (M, Level, X, Y);
         if E.X in X .. X + MenuWidth (M, Level) - 1
           and then E.Y in Y .. Y + Count (M, Level) + 1
         then
            declare
               Row : constant Integer := E.Y - Y;
            begin
               E.What := (if E.What = evMouseUp then evMouseUp
                          else evMouseMove);
               if Row in 1 .. Count (M, Level)
                 and then not Is_Separator (Items_At (M, Level).Element (Row))
               then
                  Truncate (M, Level);
                  M.Cursors.Replace_Element (Level, Row);
                  if Has_Child (M, Current (M, Level)) then
                     Push (M);
                  elsif E.What = evMouseUp then
                     Choose (M, E);
                     return;
                  end if;
               end if;
               E.What := evNothing;
               return;
            end;
         end if;
      end loop;
      if E.What = evMouseDown then
         CloseMenu (M);    --  a click outside closes everything
      end if;
      E.What := evNothing;
   end MouseInMenus;

   --  Keys while a menu is open.  Alt+letter is handled by the caller.
   procedure KeyInMenus (M : in out TMenuBar; E : in out TEvent) is
      Total : constant Natural := Natural (M.SubMenus.Length);
      Level : constant Positive := Depth (M);
   begin
      case E.KeyCode is
         when kbF10 => CloseMenu (M);
         when kbEsc =>
            if Level > 1 then
               Truncate (M, Level - 1);
            else
               CloseMenu (M);
            end if;
         when kbLeft =>
            if Level > 1 then
               Truncate (M, Level - 1);
            else
               OpenMenu (M, (if M.Opened = 1 then Total else M.Opened - 1));
            end if;
         when kbRight =>
            if Count (M, Level) > 0 and then Has_Child (M, Current (M, Level))
            then
               Push (M);
            else
               OpenMenu (M, (if M.Opened = Total then 1 else M.Opened + 1));
            end if;
         when kbUp => MoveItem (M, -1);
         when kbDown => MoveItem (M, 1);
         when kbEnter =>
            Choose (M, E);
            return;
         when kbChar =>
            declare
               Items : constant MenuItemVectors.Vector := Items_At (M, Level);
            begin
               for I in 1 .. Natural (Items.Length) loop
                  if IsHotKey (To_Wide_Wide_String (Items (I).Name),
                               E.CharCode)
                  then
                     M.Cursors.Replace_Element (Level, I);
                     Choose (M, E);
                     return;
                  end if;
               end loop;
            end;
         when others => null;
      end case;
      E.What := evNothing;   --  an open menu consumes the keyboard
   end KeyInMenus;

   overriding procedure HandleEvent (M : in out TMenuBar; E : in out TEvent) is
      Total : constant Natural := Natural (M.SubMenus.Length);
   begin
      if Total = 0 then
         return;
      end if;

      if E.What in evMouseDown | evMouseMove | evMouseUp then
         if E.Y = 0 then
            for I in 1 .. Total loop
               if E.X in Column (M, I) ..
                         Column (M, I) + CStrLen (Name (M, I)) + 1
                 and then E.What /= evMouseUp
                 and then M.Opened /= I
               then
                  OpenMenu (M, I);
               end if;
            end loop;
            E.What := evNothing;
         elsif M.Opened > 0 then
            MouseInMenus (M, E);
         end if;

      elsif E.What = evMouseWheel then
         if M.Opened > 0 then
            E.What := evNothing;   --  nothing behind an open menu scrolls
         end if;

      elsif E.What = evKeyDown then
         if E.Alt then
            for I in 1 .. Total loop
               if IsHotKey (Name (M, I), E.CharCode) then
                  OpenMenu (M, I);
                  E.What := evNothing;
                  return;
               end if;
            end loop;
         elsif M.Opened = 0 then
            if E.KeyCode = kbF10 then
               OpenMenu (M, 1);
               E.What := evNothing;
            end if;
         else
            KeyInMenus (M, E);
         end if;
      end if;
   end HandleEvent;

   procedure NewSubMenu (M : in out TMenuBar; Name : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      M.Building.Clear;
      M.SubMenus.Append ((Name  => To_Unbounded_Wide_Wide_String (Name),
                          Items => MenuItemVectors.Empty_Vector));
   end NewSubMenu;

   --  Appends an entry to the menu being filled.
   procedure Append_Item (M : in out TMenuBar; Item : TMenuItem) is
   begin
      if M.Building.Is_Empty then
         declare
            Menu : TSubMenu := M.SubMenus.Last_Element;
         begin
            Menu.Items.Append (Item);
            M.SubMenus.Replace_Element (M.SubMenus.Last_Index, Menu);
         end;
      else
         declare
            Index : constant Positive := M.Building.Last_Element;
            Menu  : TSubMenu := M.Nested (Index);
         begin
            Menu.Items.Append (Item);
            M.Nested.Replace_Element (Index, Menu);
         end;
      end if;
   end Append_Item;

   procedure NewItem (M : in out TMenuBar; Name : Wide_Wide_String;
                      Command : Natural) is
      Hold : Locking.Guard (Changes => True);
   begin
      Append_Item (M, (To_Unbounded_Wide_Wide_String (Name), Command, 0));
   end NewItem;

   procedure NewSeparator (M : in out TMenuBar) is
   begin
      M.NewItem ("", 0);
   end NewSeparator;

   procedure BeginSubMenu (M : in out TMenuBar; Name : Wide_Wide_String) is
      Text  : constant Unbounded_Wide_Wide_String :=
        To_Unbounded_Wide_Wide_String (Name);
      Hold : Locking.Guard (Changes => True);
      Index : constant Positive := Natural (M.Nested.Length) + 1;
   begin
      M.Nested.Append ((Name => Text, Items => MenuItemVectors.Empty_Vector));
      Append_Item (M, (Text, 0, Index));
      M.Building.Append (Index);
   end BeginSubMenu;

   procedure EndSubMenu (M : in out TMenuBar) is
      Hold : Locking.Guard (Changes => True);
   begin
      if not M.Building.Is_Empty then
         M.Building.Delete_Last;
      end if;
   end EndSubMenu;

   overriding procedure Draw (S : in out TStatusLine; P : TPainter) is
      Col : Natural := 1;
   begin
      FillRect (P, 0, 0, S.Width, 1, ' ', Black, LightGray);
      for I of S.Items loop
         declare
            Off : constant Boolean := not CommandEnabled (I.Command);
         begin
            WriteCStr (P, Col, 0, To_Wide_Wide_String (I.Text),
                       (if Off then DarkGray else Black),
                       (if Off then DarkGray else Red), LightGray);
         end;
         Col := Col + CStrLen (To_Wide_Wide_String (I.Text)) + 3;
      end loop;
   end Draw;

   --  X comes in screen coordinates; the caller has already checked Y.
   overriding procedure HandleEvent (S : in out TStatusLine; E : in out TEvent)
   is
      Col : Natural := 1;
   begin
      for I of S.Items loop
         declare
            N : constant Natural := CStrLen (To_Wide_Wide_String (I.Text));
         begin
            if (E.What = evMouseDown and then E.X in Col .. Col + N - 1)
              or else
                (E.What = evKeyDown and then E.Alt = I.Alt
                 and then ((not I.Alt and then I.KeyCode /= kbNoKey
                            and then E.KeyCode = I.KeyCode)
                           or else (I.Alt
                                    and then To_Lower (E.CharCode) = I.CharCode)))
            then
               E := (What => evCommand, Command => I.Command, others => <>);
               return;
            end if;
            Col := Col + N + 3;
         end;
      end loop;
   end HandleEvent;

   procedure NewStatusKey (S : in out TStatusLine; Text : Wide_Wide_String;
                           Command : Natural; KeyCode : TKey := kbNoKey;
                           Alt : Boolean := False;
                           CharCode : Wide_Wide_Character := ' ') is
      Hold : Locking.Guard (Changes => True);
   begin
      S.Items.Append ((To_Unbounded_Wide_Wide_String (Text), Alt, KeyCode,
                       To_Lower (CharCode), Command));
   end NewStatusKey;

end Menus;
