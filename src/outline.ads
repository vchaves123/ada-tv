--  TOutline: a tree of TNode whose branches open and close.
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Drivers; use Drivers;
with Views;   use Views;

package Outline is

   type TNode;
   type PNode is access TNode;
   package NodeVectors is new Ada.Containers.Vectors (Positive, PNode);

   type TNode is record
      Text     : Unbounded_Wide_Wide_String;
      Children : NodeVectors.Vector;
      Expanded : Boolean := False;
   end record;

   function NewNode (Text : Wide_Wide_String; Expanded : Boolean := False)
     return PNode;
   --  The parent becomes the owner of the child.
   procedure AddChild (Parent, Child : not null PNode);
   function GetText (Node : not null PNode) return Wide_Wide_String;
   function HasChildren (Node : not null PNode) return Boolean;
   procedure Expand (Node : not null PNode; Expanded : Boolean := True);

   --  Keys: arrows, PgUp, PgDn, Home, End; Right or + opens a node, Left or -
   --  closes it (Left on a closed node goes to its parent).  Enter opens or
   --  closes a node with children; on a leaf it is left to the dialog.
   --  A click on the +/- mark opens or closes the node.
   type TOutline is new TView with record
      Roots   : NodeVectors.Vector;
      Focused : Positive := 1;     --  visible row under the cursor
      TopItem : Positive := 1;     --  first visible row on screen
      Dragging : Boolean := False; --  dragging the scroll bar
   end record;
   type POutline is access all TOutline'Class;
   overriding procedure Draw (V : in out TOutline; P : TPainter);
   overriding procedure HandleEvent (V : in out TOutline; E : in out TEvent);
   overriding function Selectable (V : TOutline) return Boolean;
   --  Destroys the whole tree.
   overriding procedure Done (V : in out TOutline);

   function NewOutline (X, Y : Integer; Width, Height : Positive)
     return POutline;
   --  The outline becomes the owner of the node.
   procedure AddRoot (V : in out TOutline'Class; Node : not null PNode);
   --  Node under the cursor, or null when the outline is empty.
   function FocusedNode (V : TOutline'Class) return PNode;

end Outline;
