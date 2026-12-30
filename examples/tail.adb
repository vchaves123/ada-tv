--  Follows a file, like "tail -f": a task reads it and writes to a TTerminal,
--  which keeps scrolling while menus and dialogs are open.
--
--     ./bin/examples/tail /var/log/messages
with Ada.Command_Line;          use Ada.Command_Line;
with Ada.Streams;               use Ada.Streams;
with Ada.Streams.Stream_IO;
with Ada.Strings.Unbounded;     use Ada.Strings.Unbounded;
with Ada.Strings.UTF_Encoding;  use Ada.Strings.UTF_Encoding;
with Ada.Strings.UTF_Encoding.Wide_Wide_Strings;
with Ada.Text_IO;

with App;       use App;
with Terminals; use Terminals;
with Views;     use Views;

procedure Tail is

   cmClear : constant := cmUser;

   procedure Follow (Name : String) is
      package IO renames Ada.Streams.Stream_IO;
      use type IO.Count;

      Application : TApplication;
      Window      : constant PWindow := NewWindow (2, 1, 74, 20, "Tail");
      Log         : constant PTerminal := NewTerminal (1, 1, 72, 18);

      task Follower is
         entry Stop;
      end Follower;

      task body Follower is
         Position : IO.Positive_Count := 1;  --  first byte not read yet
         Line     : Unbounded_String;        --  read without its end yet
         Started  : Boolean := False;

         procedure Show is
         begin
            WriteLine
              (Log.all,
               Wide_Wide_Strings.Decode (UTF_8_String (To_String (Line))));
            Line := Null_Unbounded_String;
         exception
            when Encoding_Error =>
               WriteLine (Log.all, "(a line that is not UTF-8)");
               Line := Null_Unbounded_String;
         end Show;

         --  Opened each time, so that the growth of the file is seen.
         procedure Read_New is
            File  : IO.File_Type;
            Chunk : Stream_Element_Array (1 .. 4096);
            Last  : Stream_Element_Offset;
         begin
            IO.Open (File, IO.In_File, Name);
            if not Started then
               --  only the end of a long file
               Position := IO.Positive_Count'Max (1, IO.Size (File) - 8191);
               Started := True;
            elsif IO.Size (File) < Position - 1 then
               Position := 1;          --  the file was truncated
            end if;
            while Position <= IO.Size (File) loop
               IO.Set_Index (File, Position);
               IO.Read (File, Chunk, Last);
               exit when Last < Chunk'First;
               Position := Position + IO.Count (Last);
               for Byte of Chunk (1 .. Last) loop
                  if Byte = 10 then
                     Show;
                  else
                     Append (Line, Character'Val (Natural (Byte)));
                  end if;
               end loop;
            end loop;
            IO.Close (File);
         exception
            when IO.Name_Error => null;   --  not there yet: try again
         end Read_New;

      begin
         loop
            Read_New;
            select
               accept Stop;
               exit;
            or
               delay 0.2;
            end select;
         end loop;
      end Follower;

      procedure HandleCommand (Self : in out TApplication'Class;
                               Command : Natural) is
         pragma Unreferenced (Self);
      begin
         if Command = cmClear then
            Clear (Log.all);
         end if;
      end HandleCommand;

   begin
      Insert (Window.all, Log);
      Application.Insert (Window);
      Application.MenuBar.NewSubMenu ("~F~ile");
      Application.MenuBar.NewItem ("~C~lear", cmClear);
      Application.MenuBar.NewItem ("E~x~it", cmQuit);
      Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                           Alt => True, CharCode => 'x');
      Application.Run (HandleCommand'Access);
      Follower.Stop;
   end Follow;

begin
   if Argument_Count = 1 then
      Follow (Argument (1));
   else
      Ada.Text_IO.Put_Line ("usage: tail FILE");
      Set_Exit_Status (Failure);
   end if;
end Tail;
