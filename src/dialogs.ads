--  TDialog and its controls: TStaticText, TButton, TInputLine, TCheckBoxes,
--  TRadioButtons and TListBox.
--
--  Each control has a New... function that creates it at a position relative to
--  its dialog or window.  Insert it with Views.Insert, which transfers the
--  ownership.
with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Ordered_Sets;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Drivers; use Drivers;
with Views;   use Views;
with Validators; use Validators;

package Dialogs is

   --  List of strings: labels of check boxes and radio buttons, items of lists.
   package StringVectors is new Ada.Containers.Indefinite_Vectors
     (Positive, Wide_Wide_String);

   --  Window where Enter presses the default button and Esc cancels.
   type TDialog is new TWindow with private;

   --  Reference to a dialog.
   type PDialog is access all TDialog'Class;

   --  Behaves as a window, then handles Enter and Esc if no control did.
   overriding procedure HandleEvent (D : in out TDialog; E : in out TEvent);

   --  Draws the window and, after a refused OK, why it was refused.
   overriding procedure Draw (D : in out TDialog; P : TPainter);

   --  Called before the dialog closes with Command; False keeps it open.  By
   --  default cmOK and cmYes need every input line to satisfy its validator.
   function Valid (D : in out TDialog; Command : Natural) return Boolean;

   --  Shows a message on the bottom of the frame until the next key or click;
   --  for Valid.
   procedure SetError (D : in out TDialog'Class; Message : Wide_Wide_String);

   --  True for pop-up dialogs, which a click outside cancels.
   function ClosesOutside (D : TDialog) return Boolean;

   --  Called when a dialog opened with RequestPopup closes; returns a command
   --  to send to the application, or 0.
   function Closed (D : in out TDialog; Command : Natural) return Natural;

   --  Asks the application to open D over what is on screen, then call its
   --  Closed and dispose it.  Controls use it for their lists.
   procedure RequestPopup (D : PDialog);

   --  The dialog asked for, or null; for the application.
   function TakePopup return PDialog;

   --  Creates a dialog.  Run it with App.ExecView.
   function NewDialog (X, Y : Integer; Width, Height : Positive;
                       Title : Wide_Wide_String) return PDialog;

   --  A line of text that cannot be edited or focused.
   type TStaticText is new TView with private;

   --  Reference to a static text.
   type PStaticText is access all TStaticText'Class;

   --  Draws the text.
   overriding procedure Draw (V : in out TStaticText; P : TPainter);

   --  Replaces the text; the width follows it.  Locks by itself.
   procedure SetText (V : in out TStaticText'Class; Text : Wide_Wide_String);

   --  Text shown.
   function GetText (V : TStaticText'Class) return Wide_Wide_String;

   --  Creates a text as wide as Text.
   function NewStaticText (X, Y : Integer; Text : Wide_Wide_String)
     return PStaticText;

   --  A label of another control: Alt and its marked letter, or a click, give
   --  the focus to that control.
   type TLabel is new TView with private;

   --  Reference to a label.
   type PLabel is access all TLabel'Class;

   --  Draws the text, brighter while the linked control has the focus.
   overriding procedure Draw (V : in out TLabel; P : TPainter);

   --  Takes the click and Alt+letter.
   overriding procedure HandleEvent (V : in out TLabel; E : in out TEvent);

   --  The control the label belongs to.
   overriding function LinkedView (V : TLabel) return PView;

   --  Creates a label for Link, which goes in the same dialog.
   function NewLabel (X, Y : Integer; Text : Wide_Wide_String;
                      Link : access TView'Class) return PLabel;

   --  A static text with places for values: {1} to {9} in the text show the
   --  parameters set with SetParam.
   type TParamText is new TStaticText with private;

   --  Reference to a text with parameters.
   type PParamText is access all TParamText'Class;

   --  Draws the text with the parameters in place.
   overriding procedure Draw (V : in out TParamText; P : TPainter);

   --  Sets parameter 1 to 9.  Locks by itself.
   procedure SetParam (V : in out TParamText'Class; Index : Positive;
                       Value : Wide_Wide_String);

   --  Creates a text with parameters, Width columns wide.
   function NewParamText (X, Y : Integer; Width : Positive;
                          Text : Wide_Wide_String) return PParamText;

   --  A button that sends a command.  It is pressed by a click, by Enter or
   --  Space when focused, or by Alt and its marked letter.
   type TButton is new TView with private;

   --  Reference to a button.
   type PButton is access all TButton'Class;

   --  Draws the button and its shadow; marks it when focused.
   overriding procedure Draw (V : in out TButton; P : TPainter);

   --  Turns a press into an evCommand with the button's command.
   overriding procedure HandleEvent (V : in out TButton; E : in out TEvent);

   --  True while its command is enabled.
   overriding function Selectable (V : TButton) return Boolean;

   --  Replaces the label; the width follows it.  Locks by itself.
   procedure SetTitle (V : in out TButton'Class; Title : Wide_Wide_String);

   --  Creates a button.  Its width follows the title, with at least 10 columns,
   --  and it takes 2 rows.
   function NewButton (X, Y : Integer; Title : Wide_Wide_String;
                       Command : Natural; IsDefault : Boolean := False)
     return PButton;

   --  A one line text field.
   type TInputLine is new TView with private;

   --  Reference to an input line.
   type PInputLine is access all TInputLine'Class;

   --  Draws the visible part of the text and the cursor.
   overriding procedure Draw (V : in out TInputLine; P : TPainter);

   --  Edits the text: characters, Backspace, Del, Left, Right, Home, End and
   --  clicks to place the cursor.
   overriding procedure HandleEvent (V : in out TInputLine; E : in out TEvent);

   --  Always True.
   overriding function Selectable (V : TInputLine) return Boolean;

   --  Creates an empty input line with Width visible columns.
   function NewInputLine (X, Y : Integer; Width : Positive;
                          MaxLen : Positive := 255; Password : Boolean := False)
     return PInputLine;

   --  Restricts what can be typed and accepted.  The input line becomes the
   --  owner of the validator.  Locks by itself.
   procedure SetValidator (V : in out TInputLine'Class;
                           Validator : PValidator);

   --  True if there is no validator or it accepts the contents.
   function IsValid (V : TInputLine'Class) return Boolean;

   --  Frees the validator.
   overriding procedure Done (V : in out TInputLine);

   --  The button beside an input line that shows what was typed before in the
   --  fields with the same Id.  Down in the field does the same.
   type THistory is new TView with private;

   --  Reference to a history button.
   type PHistory is access all THistory'Class;

   --  Draws the button.
   overriding procedure Draw (V : in out THistory; P : TPainter);

   --  A click opens the list.
   overriding procedure HandleEvent (V : in out THistory; E : in out TEvent);

   --  Creates the button of Link, in column X.  Insert it in the same dialog.
   function NewHistory (X, Y : Integer; Link : PInputLine; Id : Positive)
     return PHistory;

   --  Adds a text to the history Id, newest first.  Accepting a dialog does it
   --  for its fields.
   procedure AddHistory (Id : Positive; Text : Wide_Wide_String);

   --  Contents of the input line.  Locks by itself.
   function GetData (V : TInputLine'Class) return Wide_Wide_String;

   --  Replaces the contents, cut at MaxLen, and puts the cursor at the end.
   --  Locks by itself.
   procedure SetData (V : in out TInputLine'Class; Data : Wide_Wide_String);

   --  Base of TCheckBoxes and TRadioButtons: a column of items, one per row.
   type TCluster is abstract new TView with private;

   --  One bit per item for check boxes, the chosen index for radio buttons.
   function Value (V : TCluster'Class) return Natural;

   --  Replaces it.  Locks by itself.
   procedure SetValue (V : in out TCluster'Class; Value : Natural);

   --  True if the item is marked.
   function Mark (V : TCluster; Item : Positive) return Boolean is abstract;

   --  What a click or Space does to the item.
   procedure Press (V : in out TCluster; Item : Positive) is abstract;

   --  Text of the mark drawn before the item.
   function Box (V : TCluster; Item : Positive) return Wide_Wide_String
     is abstract;

   --  Draws the items; highlights the current one when focused.
   overriding procedure Draw (V : in out TCluster; P : TPainter);

   --  Up and Down move, Space, a click or Alt+letter presses an item.
   overriding procedure HandleEvent (V : in out TCluster; E : in out TEvent);

   --  Always True.
   overriding function Selectable (V : TCluster) return Boolean;

   --  Checks or unchecks an item from the program.  For radio buttons, True
   --  chooses the item and False does nothing.  Items out of range are ignored.
   --  Locks by itself, as do Mark and Press.
   procedure SetMark (V : in out TCluster'Class; Item : Positive;
                      Value : Boolean);

   --  Independent options, up to 30 items.  Value has one bit per item.
   type TCheckBoxes is new TCluster with private;

   --  Reference to check boxes.
   type PCheckBoxes is access all TCheckBoxes'Class;

   --  True if the box is checked.
   overriding function Mark (V : TCheckBoxes; Item : Positive) return Boolean;

   --  Checks or unchecks the box.
   overriding procedure Press (V : in out TCheckBoxes; Item : Positive);

   --  "[X]" or "[ ]".
   overriding function Box (V : TCheckBoxes; Item : Positive)
     return Wide_Wide_String;

   --  Creates check boxes, all unchecked, one row per string.
   function NewCheckBoxes (X, Y : Integer; Width : Positive;
                           Strings : StringVectors.Vector) return PCheckBoxes;

   --  Options where exactly one is chosen.  Value is its index.
   type TRadioButtons is new TCluster with private;

   --  Reference to radio buttons.
   type PRadioButtons is access all TRadioButtons'Class;

   --  True if the item is the chosen one.
   overriding function Mark (V : TRadioButtons; Item : Positive) return Boolean;

   --  Chooses the item.
   overriding procedure Press (V : in out TRadioButtons; Item : Positive);

   --  "(•)" or "( )".
   overriding function Box (V : TRadioButtons; Item : Positive)
     return Wide_Wide_String;

   --  Creates radio buttons with the first one chosen, one row per string.
   function NewRadioButtons (X, Y : Integer; Width : Positive;
                             Strings : StringVectors.Vector)
     return PRadioButtons;

   --  Index of the chosen item, starting at 1.  Locks by itself.
   function Selected (V : TRadioButtons'Class) return Positive;

   --  Check boxes with more than two states, shown by the characters of States.
   type TMultiCheckBoxes is new TCluster with private;

   --  Reference to multi state check boxes.
   type PMultiCheckBoxes is access all TMultiCheckBoxes'Class;

   --  True if the state of the item is not the first one.
   overriding function Mark (V : TMultiCheckBoxes; Item : Positive)
     return Boolean;

   --  Goes to the next state, then back to the first.
   overriding procedure Press (V : in out TMultiCheckBoxes; Item : Positive);

   --  The character of the state between brackets.
   overriding function Box (V : TMultiCheckBoxes; Item : Positive)
     return Wide_Wide_String;

   --  State of an item, from 0.
   function State (V : TMultiCheckBoxes'Class; Item : Positive) return Natural;

   --  Sets it.  Locks by itself.
   procedure SetState (V : in out TMultiCheckBoxes'Class; Item : Positive;
                       State : Natural);

   --  Creates them, all in the first state.
   function NewMultiCheckBoxes (X, Y : Integer; Width : Positive;
                                Strings : StringVectors.Vector;
                                States : Wide_Wide_String)
     return PMultiCheckBoxes;

   --  Set of item indexes.
   package ItemSets is new Ada.Containers.Ordered_Sets (Positive);

   --  A list with a scroll bar.  Keys: Up, Down, PgUp, PgDn, Home, End, and
   --  Space to mark in a multiple selection list.
   type TListBox is new TView with private;

   --  Reference to a list box.
   type PListBox is access all TListBox'Class;

   --  Draws the visible items and the scroll bar.
   overriding procedure Draw (V : in out TListBox; P : TPainter);

   --  Handles the keys, clicks, the wheel and the scroll bar.
   overriding procedure HandleEvent (V : in out TListBox; E : in out TEvent);

   --  Always True.
   overriding function Selectable (V : TListBox) return Boolean;

   --  Creates a list box.  The last column of Width is the scroll bar.
   function NewListBox (X, Y : Integer; Width, Height : Positive;
                        List : StringVectors.Vector;
                        Multiple : Boolean := False) return PListBox;

   --  A list kept in alphabetical order; typing goes to the item that starts
   --  with what was typed.
   type TSortedListBox is new TListBox with private;

   --  Reference to a sorted list.
   type PSortedListBox is access all TSortedListBox'Class;

   --  Searches as you type, then behaves as a list.
   overriding procedure HandleEvent (V : in out TSortedListBox;
                                     E : in out TEvent);

   --  Creates a sorted list.
   function NewSortedListBox (X, Y : Integer; Width, Height : Positive;
                              List : StringVectors.Vector)
     return PSortedListBox;

   --  Replaces all the items, unmarked, and goes to the first one.  This and the
   --  operations below lock by themselves.
   procedure NewList (V : in out TListBox'Class; List : StringVectors.Vector);

   --  Appends an item.
   procedure AddItem (V : in out TListBox'Class; Item : Wide_Wide_String);

   --  Moves the cursor to an item, kept inside the list, and shows it.
   procedure FocusItem (V : in out TListBox'Class; Item : Integer);

   --  Item under the cursor, 0 if the list is empty.
   function FocusedItem (V : TListBox'Class) return Natural;

   --  Text of an item from 1 to ItemCount.
   function ItemText (V : TListBox'Class; Item : Positive)
     return Wide_Wide_String;

   --  Number of items.
   function ItemCount (V : TListBox'Class) return Natural;

   --  True if the item of a multiple selection list is marked.
   function IsSelected (V : TListBox'Class; Item : Positive) return Boolean;

   --  Marks or unmarks an item.  Items out of range are ignored.
   procedure SetSelected (V : in out TListBox'Class; Item : Positive;
                          Value : Boolean);

private

   type TDialog is new TWindow with record
      Error : Unbounded_Wide_Wide_String;   --  why OK was refused
   end record;

   type TLabel is new TView with record
      Caption : Unbounded_Wide_Wide_String;   --  with an optional ~ mark
      Link    : PView;                        --  control it belongs to
   end record;

   type TStaticText is new TView with record
      Text : Unbounded_Wide_Wide_String;   --  text shown
   end record;

   type Parameters is array (1 .. 9) of Unbounded_Wide_Wide_String;

   type TParamText is new TStaticText with record
      Params : Parameters;                 --  what {1} to {9} show
   end record;

   type TButton is new TView with record
      Title     : Unbounded_Wide_Wide_String;  --  label, with an optional ~ mark
      Command   : Natural := 0;       --  command sent when pressed
      IsDefault : Boolean := False;   --  pressed by Enter in the dialog
      Pressed   : Boolean := False;   --  the mouse is holding it down
   end record;

   type TInputLine is new TView with record
      Data     : Unbounded_Wide_Wide_String;  --  contents
      CurPos   : Natural := 0;          --  cursor position, 0 is before the text
      FirstPos : Natural := 0;          --  horizontal scroll
      MaxLen   : Positive := 255;       --  maximum length of the contents
      Password : Boolean := False;      --  shows * instead of the characters
      Checker  : PValidator;            --  what is accepted, or null
      History  : Natural := 0;          --  history Id, 0 = none
   end record;

   type THistory is new TView with record
      Link : PInputLine;
   end record;

   type TCluster is abstract new TView with record
      Strings : StringVectors.Vector;  --  labels, with optional ~ marks
      Sel     : Positive := 1;         --  item under the cursor
      Bits    : Natural := 0;          --  boxes: one each; radio: index
   end record;

   type TListBox is new TView with record
      List     : StringVectors.Vector;  --  items
      Item     : Positive := 1;        --  item under the cursor
      TopItem  : Positive := 1;        --  first item on screen
      Multiple : Boolean := False;     --  Space or click marks several items
      Marks    : ItemSets.Set;         --  marked items, when Multiple
      Dragging : Boolean := False;     --  dragging the scroll bar
   end record;

   type State_List is array (1 .. 32) of Natural;

   type TMultiCheckBoxes is new TCluster with record
      Marks_Of : Unbounded_Wide_Wide_String;    --  one character per state
      Current  : State_List := (others => 0);
   end record;

   type TSortedListBox is new TListBox with record
      Typed : Unbounded_Wide_Wide_String;       --  being searched
   end record;

   type TCheckBoxes is new TCluster with null record;

   type TRadioButtons is new TCluster with null record;

end Dialogs;
