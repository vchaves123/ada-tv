--  TScrollBar and TScroller: a scroll bar of its own and a scrollable view of
--  text lines.
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Ada.Containers.Vectors;
with Drivers; use Drivers;
with Views;   use Views;

package Scrollers is

   --  A scroll bar, vertical when taller than one row, else horizontal.
   type TScrollBar is new TView with private;

   --  Reference to a scroll bar.
   type PScrollBar is access all TScrollBar'Class;

   --  Draws the arrows, the track and the thumb.
   overriding procedure Draw (B : in out TScrollBar; P : TPainter);

   --  Arrows move one step; the track jumps and drags; the wheel moves three.
   overriding procedure HandleEvent (B : in out TScrollBar; E : in out TEvent);

   --  Creates a bar of Length cells with the range 0 .. 0.
   function NewScrollBar (X, Y : Integer; Length : Positive;
                          Vertical : Boolean := True) return PScrollBar;

   --  Sets the lowest and highest values.  Locks by itself.
   procedure SetRange (B : in out TScrollBar'Class; Low, High : Integer);

   --  Moves the thumb, kept inside the range.  Locks by itself.
   procedure SetValue (B : in out TScrollBar'Class; Value : Integer);

   --  Position of the thumb.
   function Value (B : TScrollBar'Class) return Integer;

   --  Lines of text larger than the view.  Keys: arrows, PgUp, PgDn, Home,
   --  End; the wheel scrolls.  Insert the scroll bars after the scroller.
   type TScroller is new TView with private;

   --  Reference to a scroller.
   type PScroller is access all TScroller'Class;

   --  Draws the visible lines and updates the scroll bars.
   overriding procedure Draw (S : in out TScroller; P : TPainter);

   --  Scrolls with the keyboard and the wheel.
   overriding procedure HandleEvent (S : in out TScroller; E : in out TEvent);

   --  Always True.
   overriding function Selectable (S : TScroller) return Boolean;

   --  Creates an empty scroller.
   function NewScroller (X, Y : Integer; Width, Height : Positive)
     return PScroller;

   --  Gives it its bars; either may be null.  Locks by itself.
   procedure SetScrollBars (S : in out TScroller'Class;
                            Horizontal, Vertical : PScrollBar);

   --  Appends a line.  Locks by itself.
   procedure AddLine (S : in out TScroller'Class; Line : Wide_Wide_String);

   --  Removes all the lines.  Locks by itself.
   procedure Clear (S : in out TScroller'Class);

   --  Shows column Column and line Line at the top left corner, from 0.  Locks
   --  by itself.
   procedure ScrollTo (S : in out TScroller'Class; Column, Line : Integer);

   --  First line shown, from 0.
   function TopLine (S : TScroller'Class) return Natural;

private

   type TScrollBar is new TView with record
      Position : Integer := 0;
      Low      : Integer := 0;
      High     : Integer := 0;
      Upright  : Boolean := True;
      Dragging : Boolean := False;
   end record;

   package Line_Vectors is new Ada.Containers.Vectors
     (Positive, Unbounded_Wide_Wide_String);

   type TScroller is new TView with record
      Lines        : Line_Vectors.Vector;
      Left_Column  : Natural := 0;
      First_Line   : Natural := 0;
      Longest      : Natural := 0;
      Across, Down : PScrollBar;
   end record;

end Scrollers;
