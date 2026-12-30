--  The one lock over the views, shared by the interface task and the others.
--
--  Programs use App.Lock and App.Unlock.  The widgets declare a Guard, which
--  holds the lock until the end of the scope.
with Ada.Finalization;

package Locking is

   --  Seizes the lock, waiting for it.  Its owner may seize it again.
   procedure Lock;

   --  Ends one Lock.  Does nothing if the caller does not have the lock.
   procedure Unlock;

   --  Asks for a redraw.  Nothing to do in the interface task, which draws
   --  after every turn: waking it from Idle would make it spin.
   procedure Changed;

   --  Releases the lock however many times it was seized, and says how many.
   procedure Drop (Count : out Natural);

   --  Takes back what Drop released.
   procedure Restore (Count : Natural);

   --  Says that the caller is now the interface task.
   procedure Set_Interface;

   --  Says that there is no interface task.
   procedure Clear_Interface;

   --  True in the interface task.
   function In_Interface return Boolean;

   --  Holds the lock while it exists.  With Changes, asks for a redraw.
   type Guard (Changes : Boolean) is
     new Ada.Finalization.Limited_Controlled with null record;
   --  A guard is declared for what it does, not to be used.
   pragma Unreferenced_Objects (Guard);

   --  Seizes the lock.
   overriding procedure Initialize (G : in out Guard);

   --  Releases it, after asking for a redraw if the guard says so.
   overriding procedure Finalize (G : in out Guard);

end Locking;
