--  TDeskTop and TApplication: screen, event loop and modal dialogs.
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Menus;   use Menus;
with Views;   use Views;

package App is

   type TDeskTop is new TGroup with null record;
   type PDeskTop is access all TDeskTop'Class;
   overriding procedure Draw (D : in out TDeskTop; P : TPainter);
   overriding procedure HandleEvent (D : in out TDeskTop; E : in out TEvent);

   type TApplication is tagged limited record
      DeskTop    : aliased TDeskTop;
      MenuBar    : TMenuBar;
      StatusLine : TStatusLine;
      Modal      : PDialog;
      Quit       : Boolean := False;
   end record;

   --  Runs until cmQuit.  cmQuit and cmClose are handled here; the others are
   --  delivered to OnCommand.
   procedure Run
     (Self      : in out TApplication;
      OnCommand : not null access procedure
                    (Self : in out TApplication'Class; Command : Natural));

   --  Opens the dialog as modal and returns the command that closed it.
   --  The dialog still exists, so its fields can be read; then, Dispose.
   function ExecView (Self : in out TApplication'Class;
                      D    : not null PDialog) return Natural;
   procedure Insert (Self : in out TApplication'Class; W : access TView'Class);
   procedure Dispose (D : in out PDialog);

end App;
