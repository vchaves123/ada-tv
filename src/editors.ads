--  Text editing: TMemo in a dialog, TEditor, TFileEditor and TEditWindow.
--
--  Keys: arrows, Home, End, PgUp, PgDn; Ctrl+B starts and ends a selection with
--  the keyboard (the mouse drags one); Ctrl+A selects all; Ctrl+C, Ctrl+X and
--  Ctrl+V copy, cut and paste; Ctrl+Z undoes; Ctrl+Y deletes the line.  The
--  clipboard is shared by all the editors of the program.
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Drivers;   use Drivers;
with Scrollers; use Scrollers;
with Views;     use Views;

package Editors is

   --  A text of several lines.
   type TEditor is new TView with private;

   --  Reference to an editor.
   type PEditor is access all TEditor'Class;

   --  Draws the text, the selection and the cursor.
   overriding procedure Draw (V : in out TEditor; P : TPainter);

   --  Edits the text.
   overriding procedure HandleEvent (V : in out TEditor; E : in out TEvent);

   --  Always True.
   overriding function Selectable (V : TEditor) return Boolean;

   --  Creates an empty editor.
   function NewEditor (X, Y : Integer; Width, Height : Positive)
     return PEditor;

   --  Replaces the text; lines are separated by line feeds.  Locks by itself.
   procedure SetText (V : in out TEditor'Class; Text : Wide_Wide_String);

   --  The whole text, with a line feed between lines.
   function GetText (V : TEditor'Class) return Wide_Wide_String;

   --  Types a text at the cursor, replacing the selection.  Locks by itself.
   procedure InsertText (V : in out TEditor'Class; Text : Wide_Wide_String);

   --  True if the text changed since SetText or the last save.
   function Modified (V : TEditor'Class) return Boolean;

   --  Line of the cursor, from 1.
   function CursorLine (V : TEditor'Class) return Positive;

   --  Column of the cursor, from 1.
   function CursorColumn (V : TEditor'Class) return Positive;

   --  A vertical scroll bar that follows the text, or null.  Insert it after
   --  the editor.  Locks by itself.
   procedure SetScrollBar (V : in out TEditor'Class; Bar : PScrollBar);

   --  An editor inside a dialog: Tab moves on to the next control.
   type TMemo is new TEditor with private;

   --  Reference to a memo.
   type PMemo is access all TMemo'Class;

   --  As TEditor, but leaves Tab to the dialog.
   overriding procedure HandleEvent (V : in out TMemo; E : in out TEvent);

   --  Creates an empty memo.
   function NewMemo (X, Y : Integer; Width, Height : Positive) return PMemo;

   --  An editor of a file in UTF-8.  Ctrl+S saves it.
   type TFileEditor is new TEditor with private;

   --  Reference to a file editor.
   type PFileEditor is access all TFileEditor'Class;

   --  Saves on Ctrl+S, else behaves as an editor.
   overriding procedure HandleEvent (V : in out TFileEditor;
                                     E : in out TEvent);

   --  Name of the file, empty before Load or SaveAs.
   function FileName (V : TFileEditor'Class) return Wide_Wide_String;

   --  Reads a file.  A file that does not exist gives an empty text to be
   --  created on save.  False if it cannot be read as UTF-8.
   function Load (V : in out TFileEditor'Class; Name : Wide_Wide_String)
     return Boolean;

   --  Writes the file.  False if it cannot be written or has no name.
   function Save (V : in out TFileEditor'Class) return Boolean;

   --  Saves with another name.
   function SaveAs (V : in out TFileEditor'Class; Name : Wide_Wide_String)
     return Boolean;

   --  A window with a file editor and a scroll bar.  The bottom of the frame
   --  shows the line, the column and whether the file was changed.
   type TEditWindow is new TWindow with private;

   --  Reference to an edit window.
   type PEditWindow is access all TEditWindow'Class;

   --  Draws the window and the position of the cursor.
   overriding procedure Draw (W : in out TEditWindow; P : TPainter);

   --  Creates a window that edits the file Name.
   function NewEditWindow (X, Y : Integer; Width, Height : Positive;
                           Name : Wide_Wide_String) return PEditWindow;

   --  The editor of the window.
   function Editor (W : TEditWindow'Class) return PFileEditor;

private

   package Text_Vectors is new Ada.Containers.Vectors
     (Positive, Unbounded_Wide_Wide_String);

   --  A position in the text.
   type TPlace is record
      Line   : Positive := 1;
      Column : Natural := 0;     --  characters before it
   end record;

   --  What Ctrl+Z brings back.
   type TSnapshot is record
      Lines  : Text_Vectors.Vector;
      Cursor : TPlace;
   end record;

   package Snapshot_Vectors is new Ada.Containers.Vectors
     (Positive, TSnapshot, "=" => "=");

   type TEditor is new TView with record
      Lines      : Text_Vectors.Vector;
      Cursor     : TPlace;
      Anchor     : TPlace;                --  other end of the selection
      Selecting  : Boolean := False;      --  Ctrl+B is on
      Selected   : Boolean := False;
      Top        : Positive := 1;
      Left       : Natural := 0;
      Changed    : Boolean := False;
      Typing     : Boolean := False;      --  typed characters share one undo
      Undo       : Snapshot_Vectors.Vector;
      Bar        : PScrollBar;
      Bar_Seen   : Integer := 0;          --  to tell when the bar moved
   end record;

   type TMemo is new TEditor with null record;

   type TFileEditor is new TEditor with record
      Name : Unbounded_Wide_Wide_String;
   end record;

   type TEditWindow is new TWindow with record
      Text : PFileEditor;
   end record;

end Editors;
