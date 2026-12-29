--  Base of the visual objects: TView, TGroup and TWindow.
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Drivers; use Drivers;

package Views is

   cmQuit   : constant := 1;
   cmOK     : constant := 2;
   cmCancel : constant := 3;
   cmClose  : constant := 4;
   cmUser   : constant := 100;   --  application commands start here

   --  Where to draw: view origin on screen, clipping and whether it has focus.
   type TPainter is record
      X0, Y0                   : Integer := 0;
      Left, Top, Right, Bottom : Integer := 0;   --  Right and Bottom exclusive
      Focused                  : Boolean := True;
   end record;

   function ScreenPainter return TPainter;
   procedure WriteStr (P : TPainter; X, Y : Integer; Str : Wide_Wide_String;
                       Fg, Bg : TColor);
   procedure FillRect (P : TPainter; X, Y, Width, Height : Integer;
                       Ch : Wide_Wide_Character; Fg, Bg : TColor);
   --  Writes "E~x~it": the part between ~ uses the highlight color.
   procedure WriteCStr (P : TPainter; X, Y : Integer; Str : Wide_Wide_String;
                        Fg, Highlight, Bg : TColor);
   function CStrLen (Str : Wide_Wide_String) return Natural;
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

   type TView is tagged record
      X, Y          : Integer := 0;     --  relative to the owner
      Width, Height : Natural := 0;
   end record;

   type PView is access all TView'Class;

   procedure Draw (V : in out TView; P : TPainter) is null;
   --  Whoever consumes the event sets E.What to evNothing or turns it into an
   --  evCommand.
   procedure HandleEvent (V : in out TView; E : in out TEvent) is null;
   function Selectable (V : TView) return Boolean;
   procedure Done (V : in out TView) is null;

   function Contains (V : TView'Class; X, Y : Integer) return Boolean;
   procedure Dispose (V : in out PView);

   package ViewVectors is new Ada.Containers.Vectors (Positive, PView);

   type TGroup is new TView with record
      Children : ViewVectors.Vector;    --  the last one is on top
      Current  : PView;                 --  focused child
      Capture  : PView;                 --  child receiving the drag
   end record;

   overriding procedure Draw (G : in out TGroup; P : TPainter);
   overriding procedure HandleEvent (G : in out TGroup; E : in out TEvent);
   overriding function Selectable (G : TGroup) return Boolean;
   overriding procedure Done (G : in out TGroup);

   --  The group becomes the owner of the child.
   procedure Insert (G : in out TGroup'Class; Child : access TView'Class);
   --  Removes without destroying.
   procedure Delete (G : in out TGroup'Class; Child : access TView'Class);
   procedure SelectNext (G : in out TGroup'Class; Step : Integer);
   procedure DrawChild (G : TGroup'Class; P : TPainter; Child : PView);

   type TWindow is new TGroup with record
      Title    : Unbounded_Wide_Wide_String;
      Dragging : Boolean := False;
      Grab_X   : Integer := 0;
      Grab_Y   : Integer := 0;
   end record;
   type PWindow is access all TWindow'Class;
   overriding procedure Draw (W : in out TWindow; P : TPainter);
   overriding procedure HandleEvent (W : in out TWindow; E : in out TEvent);
   overriding function Selectable (W : TWindow) return Boolean;
   function NewWindow (X, Y : Integer; Width, Height : Positive;
                       Title : Wide_Wide_String) return PWindow;

end Views;
