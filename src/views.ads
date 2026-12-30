--  Base of the visual objects: TView, TGroup and TWindow.
--
--  Every object on screen is a TView.  A TGroup is a view that owns other
--  views, and a TWindow is a framed group.
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Drivers; use Drivers;

package Views is

   --  Ends the application.  Handled by App.Run.
   cmQuit   : constant := 1;
   --  Accepts a modal dialog.
   cmOK     : constant := 2;
   --  Cancels a modal dialog.
   cmCancel : constant := 3;
   --  Closes a window.  Sent by its close box.
   cmClose  : constant := 4;
   --  First command free for applications.
   cmUser   : constant := 100;

   --  Where to draw: view origin on screen, clipping and whether it has focus.
   type TPainter is record
      X0, Y0                   : Integer := 0;   --  origin of the view
      Left, Top, Right, Bottom : Integer := 0;   --  Right and Bottom exclusive
      Focused                  : Boolean := True;  --  the view has the focus
   end record;

   --  Painter covering the whole screen.
   function ScreenPainter return TPainter;

   --  Writes Str at X, Y of the view, clipped to the painter.
   procedure WriteStr (P : TPainter; X, Y : Integer; Str : Wide_Wide_String;
                       Fg, Bg : TColor);

   --  Fills a rectangle with the character Ch.
   procedure FillRect (P : TPainter; X, Y, Width, Height : Integer;
                       Ch : Wide_Wide_Character; Fg, Bg : TColor);

   --  Writes "E~x~it": the part between ~ uses the highlight color.
   procedure WriteCStr (P : TPainter; X, Y : Integer; Str : Wide_Wide_String;
                        Fg, Highlight, Bg : TColor);

   --  Width on screen of a string with ~ marks; the marks do not count.
   function CStrLen (Str : Wide_Wide_String) return Natural;

   --  True if CharCode is the letter marked with ~ in Str, ignoring case.
   function IsHotKey (Str : Wide_Wide_String; CharCode : Wide_Wide_Character)
     return Boolean;

   --  Vertical scroll bar of lists, in column X.  Position is from 1 to Count.
   procedure DrawScrollBar (P : TPainter; X, Height, Position, Count : Integer);

   --  New position for a click or drag on row Y of the bar.  The result may be
   --  out of range.
   function ScrollBarTarget (Y, Height, Position, Count : Integer)
     return Integer;

   --  Scrolls Top by one wheel notch, keeping Position visible.
   procedure WheelScroll (Wheel, Height, Count : Integer;
                          Position, Top : in out Positive);

   --  Base of every visual object: a rectangle that draws itself and receives
   --  events.
   type TView is tagged record
      X, Y          : Integer := 0;     --  relative to the owner
      Width, Height : Natural := 0;     --  size in cells
   end record;

   --  Reference to a view of any kind.
   type PView is access all TView'Class;

   --  Draws the view.  Positions are relative to the view.
   procedure Draw (V : in out TView; P : TPainter) is null;

   --  Handles an event.  Whoever consumes the event sets E.What to evNothing or
   --  turns it into an evCommand.
   procedure HandleEvent (V : in out TView; E : in out TEvent) is null;

   --  True if the view can receive the focus.
   function Selectable (V : TView) return Boolean;

   --  Releases what the view owns.  Called by Dispose.
   procedure Done (V : in out TView) is null;

   --  True if the point, in the owner's coordinates, is inside the view.
   function Contains (V : TView'Class; X, Y : Integer) return Boolean;

   --  Calls Done, frees the view and sets V to null.
   procedure Dispose (V : in out PView);

   --  List of views.
   package ViewVectors is new Ada.Containers.Vectors (Positive, PView);

   --  A view that contains other views and routes events to them.
   type TGroup is new TView with record
      Children : ViewVectors.Vector;    --  the last one is on top
      Current  : PView;                 --  focused child
      Capture  : PView;                 --  child receiving the drag
   end record;

   --  Draws the children, the last one on top.
   overriding procedure Draw (G : in out TGroup; P : TPainter);

   --  Sends mouse events to the child under the pointer and keys to the focused
   --  child.  Tab and Shift-Tab move the focus; Alt+letter is offered to the
   --  other children.
   overriding procedure HandleEvent (G : in out TGroup; E : in out TEvent);

   --  True if some child can receive the focus.
   overriding function Selectable (G : TGroup) return Boolean;

   --  Disposes all the children.
   overriding procedure Done (G : in out TGroup);

   --  Adds a child on top.  The group becomes the owner of the child.  Locks by
   --  itself.
   procedure Insert (G : in out TGroup'Class; Child : access TView'Class);

   --  Removes a child without destroying it.  Locks by itself.
   procedure Delete (G : in out TGroup'Class; Child : access TView'Class);

   --  Moves the focus to the next selectable child (Step = 1) or to the
   --  previous one (Step = -1).
   procedure SelectNext (G : in out TGroup'Class; Step : Integer);

   --  Draws one child, clipped to the group.
   procedure DrawChild (G : TGroup'Class; P : TPainter; Child : PView);

   --  A group with a frame, a title and a close box.  It can be dragged by the
   --  title row.
   type TWindow is new TGroup with record
      Title    : Unbounded_Wide_Wide_String;  --  text on the top frame
      Dragging : Boolean := False;            --  being dragged
      Grab_X   : Integer := 0;                --  column where the drag started
      Grab_Y   : Integer := 0;                --  row where the drag started
   end record;

   --  Reference to a window.
   type PWindow is access all TWindow'Class;

   --  Replaces the title.  Locks by itself.
   procedure SetTitle (W : in out TWindow'Class; Title : Wide_Wide_String);

   --  Text on the top frame.
   function GetTitle (W : TWindow'Class) return Wide_Wide_String;

   --  Draws the frame, the title and the children.
   overriding procedure Draw (W : in out TWindow; P : TPainter);

   --  Handles the close box and the drag, then behaves as a group.
   overriding procedure HandleEvent (W : in out TWindow; E : in out TEvent);

   --  Always True: a window can have the focus even without controls.
   overriding function Selectable (W : TWindow) return Boolean;

   --  Creates a window at X, Y of the desktop.
   function NewWindow (X, Y : Integer; Width, Height : Positive;
                       Title : Wide_Wide_String) return PWindow;

end Views;
