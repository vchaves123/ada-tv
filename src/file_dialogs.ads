--  TFileDialog, to choose a file, and TChDirDialog, to choose a directory.
--
--  Run them with App.ExecView, read FileName and dispose them:
--
--     D : PDialog := PDialog (NewFileDialog ("Open"));
--     if Application.ExecView (D) = cmOK then
--        Name := PFileDialog (D).FileName;
--     end if;
--     Dispose (D);
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Dialogs; use Dialogs;
with Drivers; use Drivers;

package File_Dialogs is

   --  A name field, the directories and the files of a directory.  Enter on a
   --  directory opens it; a name with * or ? filters the files.
   type TFileDialog is new TDialog with private;

   --  Reference to a file dialog.
   type PFileDialog is access all TFileDialog'Class;

   --  Creates the dialog.  Pattern filters the files; Directory is where it
   --  starts, the current one if empty.  With Must_Exist, only an existing file
   --  is accepted.
   function NewFileDialog (Title      : Wide_Wide_String;
                           Pattern    : Wide_Wide_String := "*";
                           Directory  : Wide_Wide_String := "";
                           Must_Exist : Boolean := True) return PFileDialog;

   --  Full name of the file accepted.
   function FileName (D : TFileDialog'Class) return Wide_Wide_String;

   --  Directory being shown.
   function Directory (D : TFileDialog'Class) return Wide_Wide_String;

   --  Copies the entry under the cursor of the list to the name field.
   overriding procedure HandleEvent (D : in out TFileDialog; E : in out TEvent);

   --  Opens directories and filters; True when a file was accepted.
   overriding function Valid (D : in out TFileDialog; Command : Natural)
     return Boolean;

   --  The same dialog showing directories only.  Enter on one opens it; the OK
   --  button accepts the directory shown, read with Directory.
   type TChDirDialog is new TFileDialog with private;

   --  Reference to a directory dialog.
   type PChDirDialog is access all TChDirDialog'Class;

   --  Creates the dialog, starting at Directory or at the current one.
   function NewChDirDialog (Title     : Wide_Wide_String;
                            Directory : Wide_Wide_String := "")
     return PChDirDialog;

private

   type TFileDialog is new TDialog with record
      Folder     : Unbounded_Wide_Wide_String;  --  directory shown
      Filter     : Unbounded_Wide_Wide_String;  --  pattern of the files
      Chosen     : Unbounded_Wide_Wide_String;  --  full name accepted
      Must_Exist : Boolean := True;
      Only_Dirs  : Boolean := False;
      Name       : PInputLine;
      Files      : PListBox;
      Path       : PStaticText;
      Seen       : Natural := 0;                --  item copied to the field
      Fresh      : Boolean := True;             --  typing replaces the field
   end record;

   type TChDirDialog is new TFileDialog with null record;

end File_Dialogs;
