--  Contract between the objects and the backend.  Coordinates are in cells,
--  starting at 0.
--
--  Programs normally use only the types declared here; the subprograms are
--  called by App.
package Drivers is

   --  The sixteen text mode colors.
   type TColor is (Black, Red, Green, Brown, Blue, Magenta, Cyan, LightGray,
                   DarkGray, LightRed, LightGreen, Yellow, LightBlue,
                   LightMagenta, LightCyan, White);

   --  Kind of an event.
   type TEventKind is
     (evNothing,      --  no event, or an event already consumed
      evKeyDown,      --  a key was pressed
      evMouseDown,    --  the left button was pressed
      evMouseMove,    --  the mouse moved with the left button held
      evMouseUp,      --  the left button was released
      evMouseWheel,   --  the wheel was turned
      evCommand,      --  a command, such as cmOK
      evResize);      --  the screen changed size

   --  Key of an evKeyDown event.
   type TKey is
     (kbChar,         --  a printable character, given in CharCode
      kbEnter, kbEsc, kbTab, kbShiftTab, kbBack, kbDel,
      kbUp, kbDown, kbLeft, kbRight, kbHome, kbEnd, kbPgUp, kbPgDn,
      kbF1, kbF2, kbF3, kbF4, kbF5, kbF6, kbF7, kbF8, kbF9, kbF10,
      kbNoKey,        --  no key
      kbCtrl);        --  Ctrl and a letter, given in CharCode in lower case

   --  An input event or a command.  Only the components that make sense for
   --  What are filled in.
   type TEvent is record
      What     : TEventKind := evNothing;    --  kind of the event
      KeyCode  : TKey := kbNoKey;            --  evKeyDown: the key
      CharCode : Wide_Wide_Character := ' '; --  character typed or used with Alt
      Alt      : Boolean := False;           --  evKeyDown: Alt was held
      X, Y     : Integer := 0;    --  mouse position, relative to the receiver
      Command  : Natural := 0;    --  evCommand: the command
      Wheel    : Integer := 0;    --  evMouseWheel: -1 up, 1 down
      Right    : Boolean := False;  --  evMouseDown: it was the right button
   end record;

   --  Takes over the terminal: alternate screen, hidden cursor and mouse reports.
   --  Raises Program_Error if input and output are not a terminal.
   procedure InitVideo;

   --  Gives the terminal back as it was.
   procedure DoneVideo;

   --  Number of columns of the screen.
   function ScreenWidth return Positive;

   --  Number of rows of the screen.
   function ScreenHeight return Positive;

   --  Puts one character in the screen buffer.  Positions outside the screen
   --  are ignored and control characters become '?'.
   procedure PutChar (X, Y : Integer; Ch : Wide_Wide_Character;
                      Fg, Bg : TColor);

   --  Puts the text cursor at X, Y for the next UpdateScreen; without a call
   --  it stays hidden.  A later PutChar at the same place hides it.
   procedure SetCursor (X, Y : Integer);

   --  Sends to the terminal the cells that changed since the last call.
   procedure UpdateScreen;

   --  Waits for the next event.  Returns evNothing after a call to Wake, and
   --  about every 100 ms without events.  Raises Program_Error if the terminal
   --  closes.
   function GetEvent return TEvent;

   --  Callable from any task: makes GetEvent return now.
   procedure Wake;

end Drivers;
