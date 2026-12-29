--  TDialog and its controls: TStaticText, TButton, TInputLine, TCheckBoxes,
--  TRadioButtons and TListBox.
with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Ordered_Sets;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Drivers; use Drivers;
with Views;   use Views;

package Dialogs is

   package StringVectors is new Ada.Containers.Indefinite_Vectors
     (Positive, Wide_Wide_String);

   --  Window where Enter presses the default button and Esc cancels.
   type TDialog is new TWindow with null record;
   type PDialog is access all TDialog'Class;
   overriding procedure HandleEvent (D : in out TDialog; E : in out TEvent);
   function NewDialog (X, Y : Integer; Width, Height : Positive;
                       Title : Wide_Wide_String) return PDialog;

   type TStaticText is new TView with record
      Text : Unbounded_Wide_Wide_String;
   end record;
   type PStaticText is access all TStaticText'Class;
   overriding procedure Draw (V : in out TStaticText; P : TPainter);
   function NewStaticText (X, Y : Integer; Text : Wide_Wide_String)
     return PStaticText;

   type TButton is new TView with record
      Title     : Unbounded_Wide_Wide_String;
      Command   : Natural := 0;
      IsDefault : Boolean := False;   --  pressed by Enter in the dialog
      Pressed   : Boolean := False;
   end record;
   type PButton is access all TButton'Class;
   overriding procedure Draw (V : in out TButton; P : TPainter);
   overriding procedure HandleEvent (V : in out TButton; E : in out TEvent);
   overriding function Selectable (V : TButton) return Boolean;
   function NewButton (X, Y : Integer; Title : Wide_Wide_String;
                       Command : Natural; IsDefault : Boolean := False)
     return PButton;

   type TInputLine is new TView with record
      Data     : Unbounded_Wide_Wide_String;
      CurPos   : Natural := 0;
      FirstPos : Natural := 0;          --  horizontal scroll
      MaxLen   : Positive := 255;
      Password : Boolean := False;
   end record;
   type PInputLine is access all TInputLine'Class;
   overriding procedure Draw (V : in out TInputLine; P : TPainter);
   overriding procedure HandleEvent (V : in out TInputLine; E : in out TEvent);
   overriding function Selectable (V : TInputLine) return Boolean;
   function NewInputLine (X, Y : Integer; Width : Positive;
                          MaxLen : Positive := 255; Password : Boolean := False)
     return PInputLine;
   function GetData (V : TInputLine'Class) return Wide_Wide_String;
   procedure SetData (V : in out TInputLine'Class; Data : Wide_Wide_String);

   --  Base of TCheckBoxes and TRadioButtons.
   type TCluster is abstract new TView with record
      Strings : StringVectors.Vector;
      Sel     : Positive := 1;         --  item under the cursor
      Value   : Natural := 0;          --  bits (boxes) or index (radio)
   end record;
   function Mark (V : TCluster; Item : Positive) return Boolean is abstract;
   procedure Press (V : in out TCluster; Item : Positive) is abstract;
   function Box (V : TCluster; Item : Positive) return Wide_Wide_String
     is abstract;
   overriding procedure Draw (V : in out TCluster; P : TPainter);
   overriding procedure HandleEvent (V : in out TCluster; E : in out TEvent);
   overriding function Selectable (V : TCluster) return Boolean;

   type TCheckBoxes is new TCluster with null record;   --  up to 30 items
   type PCheckBoxes is access all TCheckBoxes'Class;
   overriding function Mark (V : TCheckBoxes; Item : Positive) return Boolean;
   overriding procedure Press (V : in out TCheckBoxes; Item : Positive);
   overriding function Box (V : TCheckBoxes; Item : Positive)
     return Wide_Wide_String;
   function NewCheckBoxes (X, Y : Integer; Width : Positive;
                           Strings : StringVectors.Vector) return PCheckBoxes;

   type TRadioButtons is new TCluster with null record;
   type PRadioButtons is access all TRadioButtons'Class;
   overriding function Mark (V : TRadioButtons; Item : Positive) return Boolean;
   overriding procedure Press (V : in out TRadioButtons; Item : Positive);
   overriding function Box (V : TRadioButtons; Item : Positive)
     return Wide_Wide_String;
   function NewRadioButtons (X, Y : Integer; Width : Positive;
                             Strings : StringVectors.Vector)
     return PRadioButtons;
   function Selected (V : TRadioButtons'Class) return Positive;

   package ItemSets is new Ada.Containers.Ordered_Sets (Positive);

   type TListBox is new TView with record
      List     : StringVectors.Vector;
      Item     : Positive := 1;        --  item under the cursor
      TopItem  : Positive := 1;
      Multiple : Boolean := False;     --  Space or click marks several items
      Marks    : ItemSets.Set;         --  marked items, when Multiple
      Dragging : Boolean := False;     --  dragging the scroll bar
   end record;
   type PListBox is access all TListBox'Class;
   overriding procedure Draw (V : in out TListBox; P : TPainter);
   overriding procedure HandleEvent (V : in out TListBox; E : in out TEvent);
   overriding function Selectable (V : TListBox) return Boolean;
   function NewListBox (X, Y : Integer; Width, Height : Positive;
                        List : StringVectors.Vector;
                        Multiple : Boolean := False) return PListBox;
   --  Marked items of a multiple selection list.  Items out of range are
   --  ignored by SetSelected.
   function IsSelected (V : TListBox'Class; Item : Positive) return Boolean;
   procedure SetSelected (V : in out TListBox'Class; Item : Positive;
                          Value : Boolean);

end Dialogs;
