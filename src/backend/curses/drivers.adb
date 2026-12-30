--  Drivers on top of curses; the work with the terminal is in screen.c.
with Interfaces.C; use Interfaces.C;

package body Drivers is

   --  Same layout as struct tv_event.
   type TRaw is record
      Kind, Key, Ch, Alt, X, Y, Wheel : int;
   end record with Convention => C;

   function C_Start return int with Import, Convention => C, External_Name => "tv_start";
   procedure C_Restore with Import, Convention => C, External_Name => "tv_restore";
   procedure C_Size (W, H : out int) with Import, Convention => C, External_Name => "tv_size";
   procedure C_Put (X, Y, Ch, Fg, Bg : int)
     with Import, Convention => C, External_Name => "tv_put";
   procedure C_Refresh with Import, Convention => C, External_Name => "tv_refresh";
   procedure C_Event (E : out TRaw; Ms : int)
     with Import, Convention => C, External_Name => "tv_event";
   procedure C_Wake with Import, Convention => C, External_Name => "tv_wake";

   Cols, Rows : Positive := 1;

   procedure Read_Size is
      W, H : int;
   begin
      C_Size (W, H);
      Cols := Positive (W);
      Rows := Positive (H);
   end Read_Size;

   procedure InitVideo is
   begin
      if C_Start /= 0 then
         raise Program_Error with "input and output must be a terminal";
      end if;
      Read_Size;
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
      Safe : constant Natural :=
        (if P < 32 or else P in 127 .. 159 then Character'Pos ('?') else P);
   begin
      if X in 0 .. Cols - 1 and then Y in 0 .. Rows - 1 then
         C_Put (int (X), int (Y), int (Safe), TColor'Pos (Fg), TColor'Pos (Bg));
      end if;
   end PutChar;

   --  curses sends only what changed
   procedure UpdateScreen is
   begin
      C_Refresh;
   end UpdateScreen;

   function GetEvent return TEvent is
      R            : TRaw;
      Old_Cols     : constant Positive := Cols;
      Old_Rows     : constant Positive := Rows;
      Closed       : constant := -1;
   begin
      C_Event (R, 100);
      if R.Kind = Closed then
         raise Program_Error with "terminal closed";
      end if;
      Read_Size;
      if Cols /= Old_Cols or else Rows /= Old_Rows
        or else R.Kind = TEventKind'Pos (evResize)
      then
         return (What => evResize, others => <>);
      end if;
      case TEventKind'Val (R.Kind) is
         when evKeyDown =>
            return (What     => evKeyDown,
                    KeyCode  => TKey'Val (R.Key),
                    CharCode => (if R.Key = 0 then Wide_Wide_Character'Val (R.Ch)
                                 else ' '),
                    Alt      => R.Alt /= 0,
                    others   => <>);
         when evMouseDown | evMouseMove | evMouseUp | evMouseWheel =>
            return (What  => TEventKind'Val (R.Kind),
                    X     => Integer (R.X),
                    Y     => Integer (R.Y),
                    Wheel => Integer (R.Wheel),
                    others => <>);
         when others =>
            return (others => <>);
      end case;
   end GetEvent;

   procedure Wake is
   begin
      C_Wake;
   end Wake;

end Drivers;
