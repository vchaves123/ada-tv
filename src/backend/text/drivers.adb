with Ada.Strings.Unbounded;                  use Ada.Strings.Unbounded;
with Ada.Strings.UTF_Encoding.Wide_Wide_Strings;
with Ada.Unchecked_Deallocation;
with Interfaces.C;                           use Interfaces.C;
with System;

package body Drivers is

   function C_Raw return int with Import, Convention => C, External_Name => "tv_raw";
   procedure C_Restore with Import, Convention => C, External_Name => "tv_restore";
   procedure C_Size (W, H : out int) with Import, Convention => C, External_Name => "tv_size";
   function C_Read (Ms : int) return int with Import, Convention => C, External_Name => "tv_read";
   procedure C_Write (S : System.Address; N : int)
     with Import, Convention => C, External_Name => "tv_write";

   type TCell is record
      Ch     : Wide_Wide_Character := ' ';
      Fg, Bg : TColor := Black;
   end record;

   type TBuffer is array (Natural range <>) of TCell;
   type TBuffer_Access is access TBuffer;
   procedure Free is new Ada.Unchecked_Deallocation (TBuffer, TBuffer_Access);

   Current, Shown : TBuffer_Access;
   Cols, Rows     : Positive := 1;
   Redraw_All     : Boolean := True;

   procedure Send (S : String) is
      Copy : aliased constant String := S;
   begin
      if Copy'Length > 0 then
         C_Write (Copy'Address, int (Copy'Length));
      end if;
   end Send;

   procedure Resize is
      W, H : int;
   begin
      C_Size (W, H);
      Cols := Positive (W);
      Rows := Positive (H);
      Free (Current);
      Free (Shown);
      Current := new TBuffer (0 .. Cols * Rows - 1);
      Shown   := new TBuffer (0 .. Cols * Rows - 1);
      Redraw_All := True;
   end Resize;

   procedure InitVideo is
   begin
      if C_Raw /= 0 then
         raise Program_Error with "input and output must be a terminal";
      end if;
      --  alternate screen, no cursor, mouse with drag in SGR format
      Send (ASCII.ESC & "[?1049h" & ASCII.ESC & "[?25l" &
            ASCII.ESC & "[?1002h" & ASCII.ESC & "[?1006h");
      Resize;
   end InitVideo;

   procedure DoneVideo is
   begin
      C_Restore;
   end DoneVideo;

   function ScreenWidth return Positive is (Cols);
   function ScreenHeight return Positive is (Rows);

   procedure PutChar (X, Y : Integer; Ch : Wide_Wide_Character;
                      Fg, Bg : TColor) is
      --  Control characters never reach the terminal.
      P : constant Natural := Wide_Wide_Character'Pos (Ch);
      Safe : constant Wide_Wide_Character :=
        (if P < 32 or else P in 127 .. 159 then '?' else Ch);
   begin
      if X in 0 .. Cols - 1 and then Y in 0 .. Rows - 1 then
         Current (Y * Cols + X) := (Safe, Fg, Bg);
      end if;
   end PutChar;

   function Image (N : Natural) return String is
      S : constant String := N'Image;
   begin
      return S (S'First + 1 .. S'Last);
   end Image;

   function Color_Code (C : TColor; Base : Natural) return String is
      P : constant Natural := TColor'Pos (C);
   begin
      return Image (if P < 8 then Base + P else Base + 60 + P - 8);
   end Color_Code;

   procedure UpdateScreen is
      Output : Unbounded_String;
      Cursor : Integer := -1;
   begin
      for I in Current'Range loop
         if Redraw_All or else Current (I) /= Shown (I) then
            if Cursor /= I or else I mod Cols = 0 then
               Append (Output, ASCII.ESC & "[" & Image (I / Cols + 1) & ";" &
                       Image (I mod Cols + 1) & "H");
            end if;
            Append (Output, ASCII.ESC & "[" & Color_Code (Current (I).Fg, 30) &
                    ";" & Color_Code (Current (I).Bg, 40) & "m");
            Append (Output, Ada.Strings.UTF_Encoding.Wide_Wide_Strings.Encode
                      ((1 => Current (I).Ch)));
            Shown (I) := Current (I);
            Cursor := I + 1;
         end if;
      end loop;
      Redraw_All := False;
      Send (To_String (Output));
   end UpdateScreen;

   --  Input ----------------------------------------------------------------

   function Next_Byte return Integer is (Integer (C_Read (30)));

   function Key_Event (K : TKey) return TEvent is
     ((What => evKeyDown, KeyCode => K, others => <>));

   function UTF8_Char (First : Natural) return TEvent is
      Extra : Natural;
      V     : Natural;
      B     : Integer;
   begin
      case First is
         when 0 .. 127   => Extra := 0; V := First;
         when 192 .. 223 => Extra := 1; V := First mod 32;
         when 224 .. 239 => Extra := 2; V := First mod 16;
         when 240 .. 247 => Extra := 3; V := First mod 8;
         when others     => return (others => <>);
      end case;
      for I in 1 .. Extra loop
         B := Next_Byte;
         if B not in 128 .. 191 then
            return (others => <>);
         end if;
         V := V * 64 + B mod 64;
      end loop;
      if V < 32 or else V > 16#10FFFF# then
         return (others => <>);
      end if;
      return (What => evKeyDown, KeyCode => kbChar,
              CharCode => Wide_Wide_Character'Val (V), others => <>);
   end UTF8_Char;

   --  ESC [ ... sequences: special keys and mouse (ESC [ < b;x;y M|m)
   function CSI_Sequence return TEvent is
      Params : array (1 .. 3) of Natural := (others => 0);
      N      : Positive := 1;
      Mouse  : Boolean := False;
      B      : Integer;
   begin
      loop
         B := Next_Byte;
         if B < 0 then
            return (others => <>);
         elsif B = Character'Pos ('<') then
            Mouse := True;
         elsif B in 48 .. 57 then
            Params (N) := Natural'Min (Params (N) * 10 + B - 48, 100_000);
         elsif B = Character'Pos (';') then
            N := Positive'Min (N + 1, 3);
         else
            exit;
         end if;
      end loop;

      if Mouse then
         --  64 is wheel up and 65 wheel down.
         if Params (1) in 64 .. 95 and then Params (1) mod 4 <= 1
           and then B = Character'Pos ('M')
         then
            return (What => evMouseWheel,
                    Wheel => (if Params (1) mod 4 = 0 then -1 else 1),
                    X => Params (2) - 1, Y => Params (3) - 1, others => <>);
         end if;
         --  Left button (0) only; 32 means motion with the button held.
         if Params (1) mod 4 /= 0 or else Params (1) >= 64 then
            return (others => <>);
         end if;
         return (What => (if B = Character'Pos ('m') then evMouseUp
                          elsif (Params (1) / 32) mod 2 = 1 then evMouseMove
                          else evMouseDown),
                 X => Params (2) - 1, Y => Params (3) - 1, others => <>);
      end if;

      case Character'Val (B) is
         when 'A' => return Key_Event (kbUp);
         when 'B' => return Key_Event (kbDown);
         when 'C' => return Key_Event (kbRight);
         when 'D' => return Key_Event (kbLeft);
         when 'H' => return Key_Event (kbHome);
         when 'F' => return Key_Event (kbEnd);
         when 'Z' => return Key_Event (kbShiftTab);
         when '~' =>
            case Params (1) is
               when 1 | 7 => return Key_Event (kbHome);
               when 3     => return Key_Event (kbDel);
               when 4 | 8 => return Key_Event (kbEnd);
               when 5     => return Key_Event (kbPgUp);
               when 6     => return Key_Event (kbPgDn);
               when 15    => return Key_Event (kbF5);
               when 17    => return Key_Event (kbF6);
               when 18    => return Key_Event (kbF7);
               when 19    => return Key_Event (kbF8);
               when 20    => return Key_Event (kbF9);
               when 21    => return Key_Event (kbF10);
               when others => return (others => <>);
            end case;
         when others => return (others => <>);
      end case;
   end CSI_Sequence;

   function Decode (B : Natural) return TEvent is
      C : Integer;
      E : TEvent;
   begin
      case B is
         when 13 | 10 => return Key_Event (kbEnter);
         when 9       => return Key_Event (kbTab);
         when 8 | 127 => return Key_Event (kbBack);
         when 27      => null;
         when others  => return UTF8_Char (B);
      end case;

      C := Next_Byte;
      if C < 0 then
         return Key_Event (kbEsc);
      elsif C = Character'Pos ('[') then
         return CSI_Sequence;
      elsif C = Character'Pos ('O') then
         case Next_Byte is
            when 80 => return Key_Event (kbF1);
            when 81 => return Key_Event (kbF2);
            when 82 => return Key_Event (kbF3);
            when 83 => return Key_Event (kbF4);
            when others => return (others => <>);
         end case;
      else
         E := UTF8_Char (C);
         E.Alt := True;
         return E;
      end if;
   end Decode;

   function GetEvent return TEvent is
      B    : int;
      W, H : int;
   begin
      loop
         B := C_Read (200);
         if B >= 0 then
            declare
               E : constant TEvent := Decode (Natural (B));
            begin
               if E.What /= evNothing then
                  return E;
               end if;
            end;
         elsif B = -2 then
            raise Program_Error with "terminal closed";
         else
            C_Size (W, H);
            if Positive (W) /= Cols or else Positive (H) /= Rows then
               Resize;
               return (What => evResize, others => <>);
            end if;
         end if;
      end loop;
   end GetEvent;

end Drivers;
