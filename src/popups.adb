package body Popups is

   function NewMenuPopup return PMenuPopup is
   begin
      return M : constant PMenuPopup := new TMenuPopup do
         M.SetBounds (0, 0, 12, 2);
         M.SetFlags ((others => False));
      end return;
   end NewMenuPopup;

   procedure NewItem (M : in out TMenuPopup'Class; Name : Wide_Wide_String;
                      Command : Natural) is
   begin
      M.Entries.Append ((To_Unbounded_Wide_Wide_String (Name), Command));
      M.SetBounds (M.X, M.Y, Natural'Max (M.Width, CStrLen (Name) + 4),
                   Natural (M.Entries.Length) + 2);
   end NewItem;

   function Chosen (M : TMenuPopup'Class) return Natural is (M.Choice);

   overriding procedure Draw (D : in out TMenuPopup; P : TPainter) is
      W : constant Natural := D.Width;
      N : constant Natural := Natural (D.Entries.Length);
   begin
      FillRect (P, 0, 0, W, D.Height, ' ', Black, LightGray);
      WriteStr (P, 0, 0, "┌" & (1 .. W - 2 => '─') & "┐", Black, LightGray);
      WriteStr (P, 0, N + 1, "└" & (1 .. W - 2 => '─') & "┘",
                Black, LightGray);
      for I in 1 .. N loop
         declare
            Item : constant TEntry := D.Entries.Element (I);
            Bg   : constant TColor :=
              (if I = D.Here then Green else LightGray);
            Off  : constant Boolean := not CommandEnabled (Item.Command);
         begin
            WriteStr (P, 0, I, "│", Black, LightGray);
            FillRect (P, 1, I, W - 2, 1, ' ', Black, Bg);
            WriteCStr (P, 2, I, To_Wide_Wide_String (Item.Name),
                       (if Off then DarkGray else Black),
                       (if Off then DarkGray else Red), Bg);
            WriteStr (P, W - 1, I, "│", Black, LightGray);
         end;
      end loop;
   end Draw;

   overriding procedure HandleEvent (D : in out TMenuPopup; E : in out TEvent)
   is
      N : constant Natural := Natural (D.Entries.Length);

      procedure Choose is
         Command : constant Natural := D.Entries.Element (D.Here).Command;
      begin
         if CommandEnabled (Command) then
            D.Choice := Command;
            E := (What => evCommand, Command => cmOK, others => <>);
         else
            E.What := evNothing;
         end if;
      end Choose;
   begin
      if N = 0 then
         TDialog (D).HandleEvent (E);
         return;
      end if;
      case E.What is
         when evMouseDown | evMouseMove | evMouseUp =>
            if E.Y in 1 .. N then
               D.Here := E.Y;
               if E.What = evMouseUp then
                  Choose;
                  return;
               end if;
            end if;
            E.What := evNothing;
         when evKeyDown =>
            case E.KeyCode is
               when kbUp =>
                  D.Here := (if D.Here = 1 then N else D.Here - 1);
                  E.What := evNothing;
               when kbDown =>
                  D.Here := (if D.Here = N then 1 else D.Here + 1);
                  E.What := evNothing;
               when kbEnter => Choose;
               when kbEsc =>
                  E := (What => evCommand, Command => cmCancel, others => <>);
               when kbChar =>
                  for I in 1 .. N loop
                     if IsHotKey (To_Wide_Wide_String
                                    (D.Entries.Element (I).Name), E.CharCode)
                     then
                        D.Here := I;
                        Choose;
                        return;
                     end if;
                  end loop;
                  E.What := evNothing;
               when others => E.What := evNothing;
            end case;
         when others => null;
      end case;
   end HandleEvent;

   overriding function ClosesOutside (D : TMenuPopup) return Boolean is
      pragma Unreferenced (D);
   begin
      return True;
   end ClosesOutside;

end Popups;
