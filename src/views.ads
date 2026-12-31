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
   --  Makes the current window fill the desktop, or restores it.  F5.
   cmZoom   : constant := 5;
   --  Starts moving and resizing the current window with the keyboard.  F8.
   cmResize : constant := 6;
   --  Answers Yes in a modal dialog.
   cmYes    : constant := 7;
   --  Answers No in a modal dialog.
   cmNo     : constant := 8;
   --  Arranges the windows side by side.
   cmTile    : constant := 9;
   --  Arranges the windows one over the other, showing every title.
   cmCascade : constant := 10;
   --  The right button was pressed where no dialog is open; see App.ContextX.
   cmContext : constant := 11;
   --  Opens the help window on the topic of the focused view.  F1.
   cmHelp    : constant := 12;
   --  First command free for applications.
   cmUser   : constant := 100;

   --  The two colors of a cell.
   type TColorPair is record
      Fg, Bg : TColor;
   end record;

   --  What each pair of colors asked by a view looks like on screen.
   type TPalette is array (TColor, TColor) of TColorPair;

   --  Text color reserved for shadows, on LightGray: it shows black in the
   --  classic colors, and a theme can change it apart from black text.
   ShadowColor : constant TColor := Brown;

   --  Text color reserved for progress bars, on Green (filled) and on Blue: it
   --  shows white in the classic colors, apart from selections and fields.
   FillColor : constant TColor := Brown;

   --  The colors as the views ask them.
   function ClassicPalette return TPalette;

   --  Palette in use.
   function GetPalette return TPalette;

   --  Changes the colors of everything on screen.  Locks by itself.
   procedure SetPalette (Palette : TPalette);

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

   --  Shows the text cursor at X, Y of the view, if the painter covers it.
   --  Draw it after the cell: whatever is drawn there later hides it.
   procedure PlaceCursor (P : TPainter; X, Y : Integer);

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

   --  How a view follows a change of size of its window, as in Turbo Vision:
   --  its left, top, right (gfGrowHiX) or bottom (gfGrowHiY) side moves along.
   type TGrowFlag is (gfGrowLoX, gfGrowLoY, gfGrowHiX, gfGrowHiY);

   --  The grow flags of one view.
   type TGrowMode is array (TGrowFlag) of Boolean;

   --  Base of every visual object: a rectangle that draws itself and receives
   --  events.
   type TView is tagged private;

   --  Reference to a view of any kind.
   type PView is access all TView'Class;

   --  Column of the left side, relative to the owner.
   function X (V : TView'Class) return Integer;

   --  Row of the top, relative to the owner.
   function Y (V : TView'Class) return Integer;

   --  Columns taken by the view.
   function Width (V : TView'Class) return Natural;

   --  Rows taken by the view.
   function Height (V : TView'Class) return Natural;

   --  How the view follows a change of size of its window.
   function GrowMode (V : TView'Class) return TGrowMode;

   --  Sets how the view follows its window.  Locks by itself.
   procedure SetGrowMode (V : in out TView'Class; Mode : TGrowMode);

   --  Places and sizes the view; the children of a group stay as they are (see
   --  Locate for windows).  Locks by itself.
   procedure SetBounds (V : in out TView'Class; X, Y : Integer;
                        Width, Height : Natural);

   --  Moves the view.  Locks by itself.
   procedure MoveTo (V : in out TView'Class; X, Y : Integer);

   --  Column on screen where the view was drawn last.
   function ScreenX (V : TView'Class) return Integer;

   --  Row on screen where the view was drawn last.
   function ScreenY (V : TView'Class) return Integer;

   --  Help topic of the view, 0 for none; see package Help.
   function HelpCtx (V : TView'Class) return Natural;

   --  Sets the help topic.  Locks by itself.
   procedure SetHelpCtx (V : in out TView'Class; Topic : Natural);

   --  View that takes the focus in place of this one, such as the field of a
   --  label; null for most views.
   function LinkedView (V : TView) return PView;

   --  Lets the command be chosen again.  Locks by itself.
   procedure EnableCommand (Command : Natural);

   --  Menus, status line and buttons show the command dimmed and do not send
   --  it.  Locks by itself.
   procedure DisableCommand (Command : Natural);

   --  True unless the command was disabled.
   function CommandEnabled (Command : Natural) return Boolean;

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

   --  A view that contains other views and routes events to them.
   type TGroup is new TView with private;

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

   --  Number of children.
   function ChildCount (G : TGroup'Class) return Natural;

   --  Child from 1, at the bottom, to ChildCount, on top.
   function Child (G : TGroup'Class; Index : Positive) return PView;

   --  The focused child, or null.
   function Current (G : TGroup'Class) return PView;

   --  Gives the focus to a child.  Locks by itself.
   procedure SetCurrent (G : in out TGroup'Class; Child : access TView'Class);

   --  Puts a child on top of the others and gives it the focus.  Locks by
   --  itself.
   procedure MakeFirst (G : in out TGroup'Class; Child : access TView'Class);

   --  Draws one child, clipped to the group.
   procedure DrawChild (G : TGroup'Class; P : TPainter; Child : PView);

   --  What the user may do to a window, as in Turbo Vision: drag it by the
   --  title row (wfMove), resize it by the bottom right corner (wfGrow), close
   --  it (wfClose) and make it fill the desktop (wfZoom).
   type TWindowFlag is (wfMove, wfGrow, wfClose, wfZoom);

   --  The flags of one window.
   type TWindowFlags is array (TWindowFlag) of Boolean;

   --  A group with a frame and a title.  Its flags say what the user may do.
   type TWindow is new TGroup with private;

   --  Reference to a window.
   type PWindow is access all TWindow'Class;

   --  Sets what the user may do to the window.  Locks by itself.
   procedure SetFlags (W : in out TWindow'Class; Flags : TWindowFlags);

   --  True if the user may do that to the window.
   function HasFlag (W : TWindow'Class; Flag : TWindowFlag) return Boolean;

   --  True if the window fills the desktop.
   function IsZoomed (W : TWindow'Class) return Boolean;

   --  Number shown on the frame, 0 for none.  Alt and the digit bring the
   --  window to the front.
   function Number (W : TWindow'Class) return Natural;

   --  Replaces the number; the application gives one to each new window.
   --  Locks by itself.
   procedure SetNumber (W : in out TWindow'Class; Number : Natural);

   --  Moves and resizes the window; the children with a GrowMode follow.  The
   --  size is kept large enough for the frame and for them.  Locks by itself.
   procedure Locate (W : in out TWindow'Class; X, Y, Width, Height : Integer);

   --  Fills a desktop of that size, or goes back.  Locks by itself.
   procedure Zoom (W : in out TWindow'Class; Width, Height : Natural);

   --  Starts moving and resizing with the keyboard, within that desktop size:
   --  arrows change, Tab swaps move and size, Enter keeps and Esc undoes.
   procedure StartResize (W : in out TWindow'Class; Width, Height : Natural);

   --  Ends it, keeping the new bounds or not.
   procedure EndResize (W : in out TWindow'Class; Keep : Boolean := True);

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

private

   --  List of views.
   package ViewVectors is new Ada.Containers.Vectors (Positive, PView);

   type TView is tagged record
      Left, Top      : Integer := 0;     --  relative to the owner
      Size_X, Size_Y : Natural := 0;     --  size in cells
      Grow           : TGrowMode := (others => False);
      Seen_X, Seen_Y : Integer := 0;     --  place on screen when last drawn
      Topic          : Natural := 0;     --  help
   end record;

   type TGroup is new TView with record
      Kids       : ViewVectors.Vector;   --  the last one is on top
      Focus_View : PView;                --  focused child
      Capture    : PView;                --  child receiving the drag
   end record;

   --  Whether a window is being moved or resized, by keyboard or mouse.
   type TWindowMode is (wmNone, wmMove, wmSize);

   --  Position and size of a window.
   type TBounds is record
      X, Y          : Integer := 0;
      Width, Height : Natural := 0;
   end record;

   type TWindow is new TGroup with record
      Caption  : Unbounded_Wide_Wide_String;  --  text on the top frame
      Dragging : Boolean := False;            --  being dragged
      Grab_X   : Integer := 0;                --  column where the drag started
      Grab_Y   : Integer := 0;                --  row where the drag started
      Allowed  : TWindowFlags := (others => True);  --  what the user may do
      Mode     : TWindowMode := wmNone;       --  moved or resized now
      Zoomed   : Boolean := False;            --  fills the desktop
      Restore  : TBounds;                     --  bounds before the zoom
      Start    : TBounds;                     --  bounds before the keyboard
      Limit_Width, Limit_Height : Natural := 0;  --  largest size by keyboard
      Num      : Natural := 0;                --  number on the frame
   end record;

end Views;
