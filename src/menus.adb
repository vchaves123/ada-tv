with Ada.Wide_Wide_Characters.Handling; use Ada.Wide_Wide_Characters.Handling;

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

   function MenuWidth (M : TMenuBar) return Positive is
      W : Positive := 12;
   begin
      for I of M.SubMenus (M.Opened).Items loop
         W := Positive'Max (W, CStrLen (To_Wide_Wide_String (I.Name)) + 4);
      end loop;
      return W;
   end MenuWidth;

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
      if M.Opened = 0 then
         return;
      end if;
      declare
         X : constant Natural := Column (M, M.Opened);
         W : constant Positive := MenuWidth (M);
         N : constant Natural :=
           Natural (M.SubMenus (M.Opened).Items.Length);
      begin
         FillRect (P, X, 1, W, N + 2, ' ', Black, LightGray);
         WriteStr (P, X, 1, "┌" & (1 .. W - 2 => '─') & "┐", Black, LightGray);
         WriteStr (P, X, N + 2, "└" & (1 .. W - 2 => '─') & "┘",
                   Black, LightGray);
         for I in 1 .. N loop
            declare
               Bg : constant TColor :=
                 (if I = M.Item then Green else LightGray);
            begin
               WriteStr (P, X, I + 1, "│", Black, LightGray);
               FillRect (P, X + 1, I + 1, W - 2, 1, ' ', Black, Bg);
               WriteCStr
                 (P, X + 2, I + 1,
                  To_Wide_Wide_String (M.SubMenus (M.Opened).Items (I).Name),
                  Black, Red, Bg);
               WriteStr (P, X + W - 1, I + 1, "│", Black, LightGray);
            end;
         end loop;
      end;
   end Draw;

   procedure OpenMenu (M : in out TMenuBar; I : Positive) is
   begin
      M.Opened := I;
      M.Item := 1;
   end OpenMenu;

   procedure Choose (M : in out TMenuBar; E : in out TEvent) is
      Cmd : constant Natural := M.SubMenus (M.Opened).Items (M.Item).Command;
   begin
      M.Opened := 0;
      E := (What => evCommand, Command => Cmd, others => <>);
   end Choose;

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
            if E.X in Column (M, M.Opened) ..
                      Column (M, M.Opened) + MenuWidth (M) - 1
              and then E.Y - 1 in
                         1 .. Natural (M.SubMenus (M.Opened).Items.Length)
            then
               M.Item := E.Y - 1;
               if E.What = evMouseUp then
                  Choose (M, E);
                  return;
               end if;
            elsif E.What = evMouseDown then
               M.Opened := 0;    --  a click outside closes it
            end if;
            E.What := evNothing;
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
            declare
               Items : constant MenuItemVectors.Vector :=
                 M.SubMenus (M.Opened).Items;
               N     : constant Natural := Natural (Items.Length);
            begin
               case E.KeyCode is
                  when kbEsc | kbF10 => M.Opened := 0;
                  when kbLeft =>
                     OpenMenu
                       (M, (if M.Opened = 1 then Total else M.Opened - 1));
                  when kbRight =>
                     OpenMenu
                       (M, (if M.Opened = Total then 1 else M.Opened + 1));
                  when kbUp =>
                     M.Item := (if M.Item = 1 then N else M.Item - 1);
                  when kbDown =>
                     M.Item := (if M.Item >= N then 1 else M.Item + 1);
                  when kbEnter =>
                     if N > 0 then
                        Choose (M, E);
                        return;
                     end if;
                  when kbChar =>
                     for I in 1 .. N loop
                        if IsHotKey (To_Wide_Wide_String (Items (I).Name),
                                     E.CharCode)
                        then
                           M.Item := I;
                           Choose (M, E);
                           return;
                        end if;
                     end loop;
                  when others => null;
               end case;
               E.What := evNothing;   --  an open menu consumes the keyboard
            end;
         end if;
      end if;
   end HandleEvent;

   procedure NewSubMenu (M : in out TMenuBar; Name : Wide_Wide_String) is
   begin
      M.SubMenus.Append ((Name  => To_Unbounded_Wide_Wide_String (Name),
                          Items => MenuItemVectors.Empty_Vector));
   end NewSubMenu;

   procedure NewItem (M : in out TMenuBar; Name : Wide_Wide_String;
                      Command : Natural) is
      Last : TSubMenu := M.SubMenus.Last_Element;
   begin
      Last.Items.Append ((To_Unbounded_Wide_Wide_String (Name), Command));
      M.SubMenus.Replace_Element (M.SubMenus.Last_Index, Last);
   end NewItem;

   overriding procedure Draw (S : in out TStatusLine; P : TPainter) is
      Col : Natural := 1;
   begin
      FillRect (P, 0, 0, S.Width, 1, ' ', Black, LightGray);
      for I of S.Items loop
         WriteCStr (P, Col, 0, To_Wide_Wide_String (I.Text),
                    Black, Red, LightGray);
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
   begin
      S.Items.Append ((To_Unbounded_Wide_Wide_String (Text), Alt, KeyCode,
                       To_Lower (CharCode), Command));
   end NewStatusKey;

end Menus;
