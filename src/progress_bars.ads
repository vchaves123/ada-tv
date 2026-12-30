--  TProgressBar: how much of a job is done.  Not part of Turbo Vision.
--
--  SetProgress is callable from any task; the screen follows while App.Run or a
--  dialog waits for events, so a long job runs in a task of its own and never
--  stops the interface.
with Views; use Views;

package Progress_Bars is

   --  A bar filled in proportion to the work done, with the percentage in the
   --  middle.  It does not take the focus.
   type TProgressBar is new TView with null record;

   --  Reference to a progress bar.
   type PProgressBar is access all TProgressBar'Class;

   --  Creates an empty bar of Width cells; Total is the value that fills it.
   function NewProgressBar (X, Y : Integer; Width : Positive;
                            Total : Positive := 100) return PProgressBar;

   --  Sets how much is done, up to Total.  Updating a disposed bar does nothing,
   --  but stop the task when its dialog closes: a bar created later may take the
   --  same place in memory and would then receive the old values.
   procedure SetProgress (B : in out TProgressBar'Class; Value : Natural);

   --  The value last set.
   function GetProgress (B : TProgressBar'Class) return Natural;

   --  Draws the bar.
   overriding procedure Draw (B : in out TProgressBar; P : TPainter);

   --  Releases the value.
   overriding procedure Done (B : in out TProgressBar);

end Progress_Bars;
