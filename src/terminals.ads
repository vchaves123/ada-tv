--  TTerminal: a read only view of program output, after Turbo Vision.
--
--  Write, WriteLine and Clear are callable from any task; the screen follows
--  while App.Run or a dialog waits for events.
with Drivers; use Drivers;
with Views;   use Views;

package Terminals is

   --  It follows the last line unless the user has scrolled up, and drops the
   --  oldest lines when the buffer is full.
   type TTerminal is new TView with null record;

   --  Reference to a terminal.
   type PTerminal is access all TTerminal'Class;

   --  Creates a terminal that keeps about BufSize characters.
   function NewTerminal (X, Y : Integer; Width, Height : Positive;
                         BufSize : Positive := 64 * 1024) return PTerminal;

   --  Adds text at the end; line feeds start new lines.  Writing to a disposed
   --  terminal does nothing.
   procedure Write (T : in out TTerminal'Class; Text : Wide_Wide_String);

   --  Write followed by a line feed.
   procedure WriteLine (T : in out TTerminal'Class; Text : Wide_Wide_String);

   --  Removes all the text.
   procedure Clear (T : in out TTerminal'Class);

   --  Draws the visible lines and the scroll bar.
   overriding procedure Draw (T : in out TTerminal; P : TPainter);

   --  Scrolls with the arrows, PgUp, PgDn, Home, End, the wheel and the bar.
   overriding procedure HandleEvent (T : in out TTerminal; E : in out TEvent);

   --  Always True: the focus is needed to scroll with the keyboard.
   overriding function Selectable (T : TTerminal) return Boolean;

   --  Releases the text.
   overriding procedure Done (T : in out TTerminal);

end Terminals;
