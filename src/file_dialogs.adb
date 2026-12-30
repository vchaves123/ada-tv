with Ada.Characters.Conversions; use Ada.Characters.Conversions;
with Ada.Directories;            use Ada.Directories;
with Ada.Strings.UTF_Encoding.Wide_Wide_Strings;
with Views;                      use Views;

package body File_Dialogs is

   package Codec renames Ada.Strings.UTF_Encoding.Wide_Wide_Strings;

   package Sorting is new StringVectors.Generic_Sorting;

   function UTF8 (Name : Wide_Wide_String) return String is
     (Codec.Encode (Name));

   --  A name of the file system; bytes that are not UTF-8 are kept as they are.
   function Wide (Name : String) return Wide_Wide_String is
   begin
      return Codec.Decode (Name);
   exception
      when Ada.Strings.UTF_Encoding.Encoding_Error =>
         return To_Wide_Wide_String (Name);
   end Wide;

   function Join (Folder, Name : Wide_Wide_String) return Wide_Wide_String is
     (if Name'Length > 0 and then Name (Name'First) = '/' then Name
      elsif Folder = "/" then "/" & Name
      else Folder & "/" & Name);

   --  Fills the list with the folder: directories, ending in /, then files.
   procedure Read (D : in out TFileDialog'Class) is
      Folder : constant String := UTF8 (To_Wide_Wide_String (D.Folder));
      Dirs, Files, All_Of : StringVectors.Vector;

      procedure Collect (Into : in out StringVectors.Vector;
                         Pattern : String; Kind : File_Kind) is
         Search : Search_Type;
         Item   : Directory_Entry_Type;
      begin
         Start_Search (Search, Folder, Pattern,
                       (Directory => Kind = Directory,
                        Ordinary_File => Kind = Ordinary_File,
                        Special_File => False));
         while More_Entries (Search) loop
            Get_Next_Entry (Search, Item);
            declare
               Name : constant String := Simple_Name (Item);
            begin
               if Name (Name'First) /= '.' then
                  Into.Append (Wide (Name)
                               & (if Kind = Directory then "/" else ""));
               end if;
            end;
         end loop;
         End_Search (Search);
      exception
         when others => null;    --  a directory that cannot be read is empty
      end Collect;
   begin
      Collect (Dirs, "*", Directory);
      Sorting.Sort (Dirs);
      if Folder /= "/" then
         All_Of.Append ("../");
      end if;
      for Name of Dirs loop
         All_Of.Append (Name);
      end loop;
      if not D.Only_Dirs then
         Collect (Files, UTF8 (To_Wide_Wide_String (D.Filter)), Ordinary_File);
         Sorting.Sort (Files);
         for Name of Files loop
            All_Of.Append (Name);
         end loop;
      end if;
      D.Files.NewList (All_Of);
      D.Seen := D.Files.FocusedItem;
      D.Path.SetText (To_Wide_Wide_String (D.Folder));
      D.Name.SetData (To_Wide_Wide_String
                        (if D.Only_Dirs then D.Folder else D.Filter));
      D.Fresh := True;
   end Read;

   procedure Open (D : in out TFileDialog'Class; Path : Wide_Wide_String) is
   begin
      D.Folder := To_Unbounded_Wide_Wide_String
        (Wide (Full_Name (UTF8 (Path))));
      Read (D);
   end Open;

   function Exists_As (Path : Wide_Wide_String; Kind : File_Kind)
     return Boolean is
   begin
      return Exists (UTF8 (Path))
        and then Ada.Directories.Kind (UTF8 (Path)) = Kind;
   exception
      when others => return False;
   end Exists_As;

   procedure Build (D : in out TFileDialog'Class; Title : Wide_Wide_String;
                    Pattern, Folder : Wide_Wide_String;
                    Must_Exist, Only_Dirs : Boolean) is
   begin
      D.SetBounds (10, 1, 60, 20);
      D.SetTitle (Title);
      D.SetFlags ((wfMove | wfClose => True, others => False));
      D.Filter := To_Unbounded_Wide_Wide_String (Pattern);
      D.Must_Exist := Must_Exist;
      D.Only_Dirs := Only_Dirs;
      D.Name := NewInputLine (3, 3, 54, MaxLen => 1024);
      D.Files := NewListBox (3, 6, 54, 9, StringVectors.Empty_Vector);
      D.Path := NewStaticText (3, 15, "");
      D.Insert (D.Name);
      D.Insert (NewLabel (3, 2, "~N~ame:", D.Name));
      D.Insert (D.Files);
      D.Insert (NewLabel (3, 5, (if Only_Dirs then "~D~irectories:"
                                 else "~F~iles:"), D.Files));
      D.Insert (D.Path);
      D.Insert (NewButton (17, 17, "O~K~", cmOK, IsDefault => True));
      D.Insert (NewButton (33, 17, "~C~ancel", cmCancel));
      begin
         Open (D, (if Folder = "" then Wide (Current_Directory) else Folder));
      exception
         when others => Open (D, Wide (Current_Directory));
      end;
   end Build;

   function NewFileDialog (Title      : Wide_Wide_String;
                           Pattern    : Wide_Wide_String := "*";
                           Directory  : Wide_Wide_String := "";
                           Must_Exist : Boolean := True) return PFileDialog is
   begin
      return D : constant PFileDialog := new TFileDialog do
         Build (D.all, Title, Pattern, Directory, Must_Exist,
                Only_Dirs => False);
      end return;
   end NewFileDialog;

   function NewChDirDialog (Title     : Wide_Wide_String;
                            Directory : Wide_Wide_String := "")
     return PChDirDialog is
   begin
      return D : constant PChDirDialog := new TChDirDialog do
         Build (D.all, Title, "*", Directory, Must_Exist => True,
                Only_Dirs => True);
      end return;
   end NewChDirDialog;

   function FileName (D : TFileDialog'Class) return Wide_Wide_String is
     (To_Wide_Wide_String (D.Chosen));

   function Directory (D : TFileDialog'Class) return Wide_Wide_String is
     (To_Wide_Wide_String (D.Folder));

   function List_Has_Focus (D : TFileDialog'Class) return Boolean is
   begin
      return D.Current = PView (D.Files);
   end List_Has_Focus;

   overriding procedure HandleEvent (D : in out TFileDialog; E : in out TEvent)
   is
      Had_Focus : constant Boolean := List_Has_Focus (D);
   begin
      --  as in Turbo Vision, the first character replaces what is offered
      if E.What = evKeyDown and then not E.Alt
        and then D.Current = PView (D.Name)
      then
         if E.KeyCode = kbChar and then D.Fresh then
            D.Name.SetData ("");
         end if;
         D.Fresh := False;
      elsif E.What = evMouseDown then
         D.Fresh := False;
      end if;
      TDialog (D).HandleEvent (E);
      if not D.Only_Dirs and then List_Has_Focus (D)
        and then D.Files.FocusedItem > 0
        and then (not Had_Focus or else D.Files.FocusedItem /= D.Seen)
      then
         D.Seen := D.Files.FocusedItem;
         D.Name.SetData (D.Files.ItemText (D.Seen));
         D.Fresh := True;
      end if;
   end HandleEvent;

   overriding function Valid (D : in out TFileDialog; Command : Natural)
     return Boolean is
      Folder : constant Wide_Wide_String := To_Wide_Wide_String (D.Folder);
      In_List : constant Boolean :=
        List_Has_Focus (D) and then D.Files.FocusedItem > 0;
      Text : constant Wide_Wide_String :=
        (if In_List then D.Files.ItemText (D.Files.FocusedItem)
         else D.Name.GetData);
      Path : constant Wide_Wide_String := Join (Folder, Text);
   begin
      if Command /= cmOK then
         return True;
      elsif D.Only_Dirs then
         --  the OK button takes what is shown; a list entry or a typed path
         --  is opened first
         if (In_List or else Text /= Folder)
           and then Exists_As (Path, Ada.Directories.Directory)
         then
            Open (D, Path);
            return False;
         elsif Text /= Folder and then not In_List then
            D.SetError ("Not a directory");
            return False;
         end if;
         D.Chosen := D.Folder;
         return True;
      elsif Text = "" then
         return False;
      elsif (for some C of Text => C in '*' | '?') then
         D.Filter := To_Unbounded_Wide_Wide_String (Text);
         Read (D);
         return False;
      elsif Exists_As (Path, Ada.Directories.Directory) then
         Open (D, Path);
         return False;
      elsif D.Must_Exist and then not Exists_As (Path, Ordinary_File) then
         D.SetError ("File not found");
         return False;
      end if;
      D.Chosen := To_Unbounded_Wide_Wide_String (Path);
      return True;
   end Valid;

end File_Dialogs;
