--  A widget of our own: a welcome box that any key or click dismisses.  It is
--  a dialog, so ExecView can run it, that draws itself.
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Views;   use Views;

package Splash_Box is

   Box_Width  : constant := 40;
   Box_Height : constant := 7;

   type TSplash is new TDialog with null record;

   --  Draws the box and its text instead of a frame with controls.
   overriding procedure Draw (D : in out TSplash; P : TPainter);

   --  Turns a key or a click into cmOK, which closes the box.
   overriding procedure HandleEvent (D : in out TSplash; E : in out TEvent);

   --  A click outside the box closes it too.
   overriding function ClosesOutside (D : TSplash) return Boolean;

   --  Creates the box with its corner at X, Y of the desktop.
   function NewSplash (X, Y : Integer) return PDialog;

end Splash_Box;
