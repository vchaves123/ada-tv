with Ada.Task_Identification; use Ada.Task_Identification;
with Drivers;

package body Locking is

   protected Gate is
      entry Seize (Id : Task_Id);
      procedure Deepen;
      procedure Release;
      procedure Drop (Id : Task_Id; Count : out Natural);
      function Owner return Task_Id;
      procedure Set_Interface (Id : Task_Id);
      function Interface_Task return Task_Id;
   private
      Holder : Task_Id := Null_Task_Id;
      Depth  : Natural := 0;
      Screen : Task_Id := Null_Task_Id;
   end Gate;

   protected body Gate is

      entry Seize (Id : Task_Id) when Depth = 0 is
      begin
         Holder := Id;
         Depth := 1;
      end Seize;

      procedure Deepen is
      begin
         Depth := Depth + 1;
      end Deepen;

      procedure Release is
      begin
         Depth := Depth - 1;
         if Depth = 0 then
            Holder := Null_Task_Id;
         end if;
      end Release;

      procedure Drop (Id : Task_Id; Count : out Natural) is
      begin
         Count := 0;
         if Holder = Id then
            Count := Depth;
            Depth := 0;
            Holder := Null_Task_Id;
         end if;
      end Drop;

      function Owner return Task_Id is (Holder);

      procedure Set_Interface (Id : Task_Id) is
      begin
         Screen := Id;
      end Set_Interface;

      function Interface_Task return Task_Id is (Screen);

   end Gate;

   procedure Lock is
   begin
      if Gate.Owner = Current_Task then
         Gate.Deepen;
      else
         Gate.Seize (Current_Task);
      end if;
   end Lock;

   procedure Unlock is
   begin
      if Gate.Owner = Current_Task then
         Gate.Release;
      end if;
   end Unlock;

   procedure Changed is
   begin
      if not In_Interface then
         Drivers.Wake;
      end if;
   end Changed;

   procedure Drop (Count : out Natural) is
   begin
      Gate.Drop (Current_Task, Count);
   end Drop;

   procedure Restore (Count : Natural) is
   begin
      for I in 1 .. Count loop
         Lock;
      end loop;
   end Restore;

   procedure Set_Interface is
   begin
      Gate.Set_Interface (Current_Task);
   end Set_Interface;

   procedure Clear_Interface is
   begin
      Gate.Set_Interface (Null_Task_Id);
   end Clear_Interface;

   function In_Interface return Boolean is
     (Gate.Interface_Task = Current_Task);

   overriding procedure Initialize (G : in out Guard) is
      pragma Unreferenced (G);
   begin
      Lock;
   end Initialize;

   overriding procedure Finalize (G : in out Guard) is
   begin
      if G.Changes then
         Changed;
      end if;
      Unlock;
   end Finalize;

end Locking;
