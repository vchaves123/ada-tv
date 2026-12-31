with Ada.Containers.Vectors;
with Drivers; use Drivers;
with Locking;
with System; use System;

--  The value is kept here, found by the address of the view, so that a task may
--  still set it after the view has been disposed.
package body Progress_Bars is

   type TEntry is record
      Owner : Address;
      Value : Natural;
      Total : Positive;
   end record;

   package EntryVectors is new Ada.Containers.Vectors (Positive, TEntry);

   protected Store is
      procedure Register (Owner : Address; Total : Positive);
      procedure Remove (Owner : Address);
      procedure Set (Owner : Address; Value : Natural; Changed : out Boolean);
      function Get (Owner : Address) return TEntry;
   private
      Entries : EntryVectors.Vector;
   end Store;

   protected body Store is

      function Find (Owner : Address) return Natural is
      begin
         for I in 1 .. Natural (Entries.Length) loop
            if Entries (I).Owner = Owner then
               return I;
            end if;
         end loop;
         return 0;
      end Find;

      procedure Register (Owner : Address; Total : Positive) is
      begin
         Entries.Append ((Owner, 0, Total));
      end Register;

      procedure Remove (Owner : Address) is
         I : constant Natural := Find (Owner);
      begin
         if I > 0 then
            Entries.Delete (I);
         end if;
      end Remove;

      procedure Set (Owner : Address; Value : Natural; Changed : out Boolean) is
         I : constant Natural := Find (Owner);
      begin
         Changed := False;
         if I > 0 then
            declare
               Item : TEntry := Entries (I);
               New_Value : constant Natural := Natural'Min (Value, Item.Total);
            begin
               Changed := New_Value /= Item.Value;
               Item.Value := New_Value;
               Entries.Replace_Element (I, Item);
            end;
         end if;
      end Set;

      function Get (Owner : Address) return TEntry is
         I : constant Natural := Find (Owner);
      begin
         return (if I > 0 then Entries (I) else (Owner, 0, 1));
      end Get;

   end Store;

   function NewProgressBar (X, Y : Integer; Width : Positive;
                            Total : Positive := 100) return PProgressBar is
      B : constant PProgressBar :=
        new TProgressBar'(TView with null record);
   begin
      B.SetBounds (X, Y, Width, 1);
      Store.Register (B.all'Address, Total);
      return B;
   end NewProgressBar;

   procedure SetProgress (B : in out TProgressBar'Class; Value : Natural) is
      Changed : Boolean;
   begin
      Store.Set (B'Address, Value, Changed);
      --  a job that reports the same value many times must not redraw each time
      if Changed then
         Locking.Changed;
      end if;
   end SetProgress;

   function GetProgress (B : TProgressBar'Class) return Natural is
   begin
      return Store.Get (B'Address).Value;
   end GetProgress;

   overriding procedure Draw (B : in out TProgressBar; P : TPainter) is
      Item    : constant TEntry := Store.Get (B'Address);
      Ratio   : constant Long_Float :=
        Long_Float (Item.Value) / Long_Float (Item.Total);
      --  rounded down: full and 100% only when the work is done
      Filled  : constant Natural :=
        Natural (Long_Float'Floor (Ratio * Long_Float (B.Width)));
      Percent : constant Natural :=
        Natural (Long_Float'Floor (Ratio * 100.0));
      Image   : constant Wide_Wide_String :=
        Natural'Wide_Wide_Image (Percent) & "%";
      Label   : constant Wide_Wide_String :=
        Image (Image'First + 1 .. Image'Last);
      Start   : constant Integer := (B.Width - Label'Length) / 2;
   begin
      for I in 0 .. B.Width - 1 loop
         declare
            Char : constant Wide_Wide_String :=
              (if I in Start .. Start + Label'Length - 1
               then (1 => Label (Label'First + I - Start))
               else " ");
         begin
            WriteStr (P, I, 0, Char, FillColor,
                      (if I < Filled then Green else Blue));
         end;
      end loop;
   end Draw;

   overriding procedure Done (B : in out TProgressBar) is
   begin
      Store.Remove (B'Address);
   end Done;

end Progress_Bars;
