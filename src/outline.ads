--  TOutline: a tree of TNode whose branches open and close.
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Drivers; use Drivers;
with Views;   use Views;

package Outline is

   --  One entry of the tree.
   type TNode is limited private;

   --  Reference to a node.
   type PNode is access TNode;

   --  Creates a node without children.
   function NewNode (Text : Wide_Wide_String; Expanded : Boolean := False)
     return PNode;

   --  Appends a child.  The parent becomes the owner of the child.  This and the
   --  other operations on nodes lock by themselves.
   procedure AddChild (Parent, Child : not null PNode);

   --  Label of the node.
   function GetText (Node : not null PNode) return Wide_Wide_String;

   --  Replaces the label.
   procedure SetText (Node : not null PNode; Text : Wide_Wide_String);

   --  True if the children of the node are visible.
   function IsExpanded (Node : not null PNode) return Boolean;

   --  True if the node has at least one child.
   function HasChildren (Node : not null PNode) return Boolean;

   --  Opens the node, or closes it with Expanded => False.
   procedure Expand (Node : not null PNode; Expanded : Boolean := True);

   --  The tree view.  Keys: arrows, PgUp, PgDn, Home, End; Right or + opens a
   --  node, Left or - closes it (Left on a closed node goes to its parent).
   --  Enter opens or closes a node with children; on a leaf it is left to the
   --  dialog.  A click on the +/- mark opens or closes the node.
   type TOutline is new TView with private;

   --  Reference to an outline.
   type POutline is access all TOutline'Class;

   --  Draws the visible rows, the branch lines and the scroll bar.
   overriding procedure Draw (V : in out TOutline; P : TPainter);

   --  Handles the keys, clicks, the wheel and the scroll bar.
   overriding procedure HandleEvent (V : in out TOutline; E : in out TEvent);

   --  Always True.
   overriding function Selectable (V : TOutline) return Boolean;

   --  Destroys the whole tree.
   overriding procedure Done (V : in out TOutline);

   --  Creates an empty outline.  The last column of Width is the scroll bar.
   function NewOutline (X, Y : Integer; Width, Height : Positive)
     return POutline;

   --  Appends a node to the first level.  The outline becomes its owner.  Locks
   --  by itself.
   procedure AddRoot (V : in out TOutline'Class; Node : not null PNode);

   --  Node under the cursor, or null when the outline is empty.  The node is
   --  destroyed with the outline, so read it before disposing the dialog.  Locks
   --  by itself.
   function FocusedNode (V : TOutline'Class) return PNode;

private

   package NodeVectors is new Ada.Containers.Vectors (Positive, PNode);

   type TNode is limited record
      Text     : Unbounded_Wide_Wide_String;  --  label
      Children : NodeVectors.Vector;          --  nodes below this one
      Expanded : Boolean := False;            --  the children are visible
   end record;

   type TOutline is new TView with record
      Roots   : NodeVectors.Vector;  --  nodes of the first level
      Focused : Positive := 1;     --  visible row under the cursor
      TopItem : Positive := 1;     --  first visible row on screen
      Dragging : Boolean := False; --  dragging the scroll bar
   end record;

end Outline;
