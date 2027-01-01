--  The Widgets menu of the demo: one dialog or window for each group of
--  controls.
with App; use App;

package Gallery is

   --  Input lines with validators and history, and a text with parameters.
   procedure Form (Application : in out TApplication'Class);

   --  Sorted list and check boxes with three states.
   procedure Lists (Application : in out TApplication'Class);

   --  A window with a scroller and two scroll bars.
   procedure Viewer (Application : in out TApplication'Class);

   --  A memo inside a dialog.
   procedure Notes (Application : in out TApplication'Class);

   --  An edit window on a file of the current folder.
   procedure Edit (Application : in out TApplication'Class;
                   Name        : Wide_Wide_String);

   --  The context menu, at the last right click.
   procedure Context (Application : in out TApplication'Class;
                      X, Y        : Integer);

   --  Opens a file in an edit window.
   procedure Open (Application : in out TApplication'Class);

   --  Chooses a directory and makes it the current one.
   procedure Change_Directory (Application : in out TApplication'Class);

   --  The color dialog.
   procedure Colors (Application : in out TApplication'Class);

   --  Fills the screen with a welcome box until a key, a click or a few
   --  seconds pass; then brings back the menu bar and the status line.
   procedure Splash (Application : in out TApplication'Class);

   --  Registers the help topics of the demo.
   procedure Register_Help;

end Gallery;
