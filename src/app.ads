--  TDeskTop and TApplication: screen, event loop and modal dialogs.
--
--  A program declares a TApplication, fills its menu bar and status line and
--  calls Run.
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Menus;   use Menus;
with Views;   use Views;

package App is

   --  The area between the menu bar and the status line, where windows live.
   type TDeskTop is new TGroup with null record;

   --  Reference to a desktop.
   type PDeskTop is access all TDeskTop'Class;

   --  Draws the background and the windows.
   overriding procedure Draw (D : in out TDeskTop; P : TPainter);

   --  Brings the clicked window to the front, cycles windows with F6 and keeps
   --  their titles reachable.
   overriding procedure HandleEvent (D : in out TDeskTop; E : in out TEvent);

   --  The whole program: desktop, menu bar and status line.
   type TApplication is tagged limited record
      DeskTop    : aliased TDeskTop;     --  where windows are inserted
      MenuBar    : TMenuBar;             --  menu at the top
      StatusLine : TStatusLine;          --  shortcuts at the bottom
      Modal      : PDialog;              --  dialog running now, or null
      Quit       : Boolean := False;     --  set to end Run
   end record;

   --  Called by the interface task when there is no event, and about every 100 ms
   --  while nothing happens.  Override it for periodic work; keep it short.
   procedure Idle (Self : in out TApplication) is null;

   --  Callable from any task: Run receives Command.  While a dialog is open,
   --  cmOK, cmCancel and cmClose close it and other commands wait.
   procedure PostCommand (Self : in out TApplication; Command : Natural);

   --  The interface runs in a task of its own and OnCommand in the caller of Run,
   --  so the screen keeps working while OnCommand is busy.  A handler that changes
   --  views already on screen does it between Lock and Unlock; Insert and ExecView
   --  lock by themselves, and a dialog not yet shown needs no lock.
   procedure Lock (Self : in out TApplication);

   --  Ends a Lock and shows the changes.  Locks may be nested.
   procedure Unlock (Self : in out TApplication);

   --  Takes over the terminal and runs until cmQuit.  cmQuit and cmClose are
   --  handled here; the other commands are delivered to OnCommand.
   procedure Run
     (Self      : in out TApplication;
      OnCommand : not null access procedure
                    (Self : in out TApplication'Class; Command : Natural));

   --  Opens the dialog as modal and returns cmOK, cmCancel or cmClose.  The
   --  dialog still exists afterwards, so its fields can be read; then, Dispose.
   function ExecView (Self : in out TApplication'Class;
                      D    : not null PDialog) return Natural;

   --  Puts a window on the desktop and gives it the focus.  The desktop becomes
   --  its owner.
   procedure Insert (Self : in out TApplication'Class; W : access TView'Class);

   --  Destroys a dialog and its controls and sets D to null.
   procedure Dispose (D : in out PDialog);

end App;
