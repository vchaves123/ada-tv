--  Contract between the objects and the backend.  Coordinates are in cells,
--  starting at 0.
package Drivers is

   type TColor is (Black, Red, Green, Brown, Blue, Magenta, Cyan, LightGray,
                   DarkGray, LightRed, LightGreen, Yellow, LightBlue,
                   LightMagenta, LightCyan, White);

   type TEventKind is (evNothing, evKeyDown, evMouseDown, evMouseMove,
                       evMouseUp, evMouseWheel, evCommand, evResize);

   type TKey is (kbChar, kbEnter, kbEsc, kbTab, kbShiftTab, kbBack, kbDel,
                 kbUp, kbDown, kbLeft, kbRight, kbHome, kbEnd, kbPgUp, kbPgDn,
                 kbF1, kbF2, kbF3, kbF4, kbF5, kbF6, kbF7, kbF8, kbF9, kbF10,
                 kbNoKey);

   type TEvent is record
      What     : TEventKind := evNothing;
      KeyCode  : TKey := kbNoKey;
      CharCode : Wide_Wide_Character := ' ';
      Alt      : Boolean := False;
      X, Y     : Integer := 0;
      Command  : Natural := 0;
      Wheel    : Integer := 0;    --  evMouseWheel: -1 up, 1 down
   end record;

   procedure InitVideo;
   procedure DoneVideo;
   function ScreenWidth return Positive;
   function ScreenHeight return Positive;
   procedure PutChar (X, Y : Integer; Ch : Wide_Wide_Character;
                      Fg, Bg : TColor);
   procedure UpdateScreen;
   function GetEvent return TEvent;   --  blocks until there is an event

end Drivers;
