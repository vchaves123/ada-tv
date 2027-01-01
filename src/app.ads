--  TDeskTop and TApplication: screen, event loop and modal dialogs.
--
--  A program declares a TApplication, fills its menu bar and status line and
--  calls Run.
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Menus;   use Menus;
with Popups;  use Popups;
with Views;   use Views;

package App is

   --  The area where windows live, by default between the menu bar and the
   --  status line.
   type TDeskTop is new TGroup with private;

   --  Reference to a desktop.
   type PDeskTop is access all TDeskTop'Class;

   --  Draws the background and the windows.
   overriding procedure Draw (D : in out TDeskTop; P : TPainter);

   --  Brings the clicked window to the front, cycles windows with F6 and keeps
   --  their titles reachable.
   overriding procedure HandleEvent (D : in out TDeskTop; E : in out TEvent);

   --  TBackground: the character repeated behind the windows and its colors.
   --  A space gives a plain color.  Locks by itself.
   procedure SetBackground (D : in out TDeskTop'Class;
                            Pattern : Wide_Wide_Character; Fg, Bg : TColor);

   --  The whole program: desktop, menu bar and status line.
   type TApplication is tagged limited private;

   --  Where windows are inserted.
   function DeskTop (Self : in out TApplication'Class) return PDeskTop;

   --  The menu at the top.
   function MenuBar (Self : in out TApplication'Class) return PMenuBar;

   --  The shortcuts at the bottom.
   function StatusLine (Self : in out TApplication'Class) return PStatusLine;

   --  As in Turbo Vision, a program may do without the menu bar.  It is then
   --  neither drawn nor given events, so F10 and Alt+letter do not open it.
   --  Locks by itself, as the two procedures below.
   procedure ShowMenuBar (Self : in out TApplication; Shown : Boolean);

   --  The same for the status line; its keys stop working while it is absent.
   procedure ShowStatusLine (Self : in out TApplication; Shown : Boolean);

   --  Rows of the screen left free above and below the desktop, one each by
   --  default, even without menu bar and status line (InitDeskTop in Turbo
   --  Vision).  Give 0, 0 for the whole screen.
   procedure SetDeskTopRows (Self : in out TApplication;
                             Above, Below : Natural);

   --  Called by the interface task when there is no event, and about every 100 ms
   --  while nothing happens.  Override it for periodic work; keep it short.
   procedure Idle (Self : in out TApplication) is null;

   --  Callable from any task: Run receives Command.  While a dialog is open,
   --  cmOK, cmCancel, cmClose, cmYes and cmNo close it; others wait.
   procedure PostCommand (Self : in out TApplication; Command : Natural);

   --  The interface runs in a task of its own and OnCommand in the caller of Run,
   --  so the screen keeps working while OnCommand is busy.  A handler that changes
   --  views already on screen does it between Lock and Unlock; Insert and ExecView
   --  lock by themselves, and a dialog not yet shown needs no lock.
   procedure Lock (Self : in out TApplication);

   --  Ends a Lock and shows the changes.  Locks may be nested.
   procedure Unlock (Self : in out TApplication);

   --  Takes over the terminal and runs until cmQuit.  cmQuit and cmClose are
   --  handled here; the other commands are delivered to OnCommand.  Commands
   --  posted before Run are delivered first, so a program can start with a
   --  splash screen.
   procedure Run
     (Self      : in out TApplication;
      OnCommand : not null access procedure
                    (Self : in out TApplication'Class; Command : Natural));

   --  Opens the dialog as modal and returns the command that
   --  closed it: cmOK, cmCancel, cmClose, cmYes or cmNo.  The
   --  dialog still exists afterwards, so its fields can be read; then, Dispose.
   function ExecView (Self : in out TApplication'Class;
                      D    : not null PDialog) return Natural;

   --  Column of the last right click, on the screen.
   function ContextX (Self : TApplication'Class) return Natural;

   --  Row of the last right click, on the screen.
   function ContextY (Self : TApplication'Class) return Natural;

   --  Opens the menu with its corner at column X and row Y of the screen, and
   --  sends the command chosen to the application.  The menu is destroyed.
   procedure Popup (Self : in out TApplication'Class; Menu : PMenuPopup;
                    X, Y : Integer);

   --  Puts a window on the desktop and gives it the focus.  The desktop becomes
   --  its owner.
   procedure Insert (Self : in out TApplication'Class; W : access TView'Class);

   --  Destroys a dialog and its controls and sets D to null.
   procedure Dispose (D : in out PDialog);

private

   type TDeskTop is new TGroup with record
      Pattern : Wide_Wide_Character := '░';
      Ink     : TColor := LightGray;
      Paper   : TColor := Blue;
   end record;

   type TApplication is tagged limited record
      Has_Bar    : Boolean := True;
      Has_Status : Boolean := True;
      Above      : Natural := 1;         --  rows outside the desktop
      Below      : Natural := 1;
      Running    : Boolean := False;     --  the screen is in use
      Desk   : aliased TDeskTop;     --  where windows are inserted
      Bar    : aliased TMenuBar;     --  menu at the top
      Status : aliased TStatusLine;  --  shortcuts at the bottom
      Modal      : PDialog;              --  dialog running now, or null
      Quit       : Boolean := False;     --  set to end Run
      Click_X    : Natural := 0;         --  last right click
      Click_Y    : Natural := 0;
   end record;

end App;
