with Ada.Unchecked_Deallocation;
with Locking;

package body Outline is

   --  One visible line of the tree.
   type TRow is record
      Node   : PNode;
      Depth  : Natural;
      Parent : Natural;                       --  row of the parent, 0 for roots
      Graph  : Unbounded_Wide_Wide_String;    --  branch lines before the mark
   end record;
   package RowVectors is new Ada.Containers.Vectors (Positive, TRow);

   function VisibleRows (V : TOutline'Class) return RowVectors.Vector is
      Rows : RowVectors.Vector;

      procedure Walk (Nodes  : NodeVectors.Vector;
                      Depth  : Natural;
                      Parent : Natural;
                      Indent : Wide_Wide_String) is
      begin
         for I in 1 .. Natural (Nodes.Length) loop
            declare
               Node : constant PNode := Nodes (I);
               Last : constant Boolean := I = Natural (Nodes.Length);
               Link : constant Wide_Wide_String :=
                 (if Depth = 0 then "" elsif Last then "└─" else "├─");
               Next : constant Wide_Wide_String :=
                 (if Depth = 0 then "" elsif Last then "  " else "│ ");
            begin
               Rows.Append ((Node, Depth, Parent,
                             To_Unbounded_Wide_Wide_String (Indent & Link)));
               if Node.Expanded then
                  Walk (Node.Children, Depth + 1, Natural (Rows.Length),
                        Indent & Next);
               end if;
            end;
         end loop;
      end Walk;
   begin
      Walk (V.Roots, 0, 0, "");
      return Rows;
   end VisibleRows;

   --  Keeps the cursor inside the tree and visible on screen.
   procedure Scroll (V : in out TOutline'Class) is
      N : constant Natural := Natural (VisibleRows (V).Length);
   begin
      if N = 0 then
         V.Focused := 1;
         V.TopItem := 1;
         return;
      end if;
      V.Focused := Positive'Min (V.Focused, N);
      V.TopItem := Positive'Min (V.TopItem, Integer'Max (1, N - V.Height + 1));
      if V.Focused < V.TopItem then
         V.TopItem := V.Focused;
      elsif V.Focused >= V.TopItem + V.Height then
         V.TopItem := V.Focused - V.Height + 1;
      end if;
   end Scroll;

   function NewNode (Text : Wide_Wide_String; Expanded : Boolean := False)
     return PNode is
   begin
      return N : constant PNode := new TNode do
         N.Text := To_Unbounded_Wide_Wide_String (Text);
         N.Expanded := Expanded;
      end return;
   end NewNode;

   procedure AddChild (Parent, Child : not null PNode) is
      Hold : Locking.Guard (Changes => True);
   begin
      Parent.Children.Append (Child);
   end AddChild;

   function GetText (Node : not null PNode) return Wide_Wide_String is
      Hold : Locking.Guard (Changes => False);
   begin
      return To_Wide_Wide_String (Node.Text);
   end GetText;

   procedure SetText (Node : not null PNode; Text : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => True);
   begin
      Node.Text := To_Unbounded_Wide_Wide_String (Text);
   end SetText;

   function HasChildren (Node : not null PNode) return Boolean is
      Hold : Locking.Guard (Changes => False);
   begin
      return not Node.Children.Is_Empty;
   end HasChildren;

   function IsExpanded (Node : not null PNode) return Boolean is
      Hold : Locking.Guard (Changes => False);
   begin
      return Node.Expanded;
   end IsExpanded;

   procedure Expand (Node : not null PNode; Expanded : Boolean := True) is
      Hold : Locking.Guard (Changes => True);
   begin
      Node.Expanded := Expanded;
   end Expand;

   overriding procedure Draw (V : in out TOutline; P : TPainter) is
      Rows : RowVectors.Vector;
      N    : Natural;
   begin
      Scroll (V);
      Rows := VisibleRows (V);
      N := Natural (Rows.Length);
      FillRect (P, 0, 0, V.Width, V.Height, ' ', Black, Cyan);
      for Line in 0 .. V.Height - 1 loop
         declare
            I  : constant Positive := V.TopItem + Line;
            Fg : TColor := Black;
            Bg : TColor := Cyan;
         begin
            exit when I > N;
            if I = V.Focused then
               Fg := (if P.Focused then White else Black);
               Bg := (if P.Focused then Green else LightGray);
               FillRect (P, 0, Line, V.Width - 1, 1, ' ', Fg, Bg);
            end if;
            declare
               Row  : constant TRow := Rows (I);
               Mark : constant Wide_Wide_String :=
                 (if not HasChildren (Row.Node) then "─ "
                  elsif Row.Node.Expanded then "- "
                  else "+ ");
            begin
               WriteStr (P, 1, Line,
                         To_Wide_Wide_String (Row.Graph) & Mark
                         & GetText (Row.Node), Fg, Bg);
            end;
         end;
      end loop;
      DrawScrollBar (P, V.Width - 1, V.Height, V.Focused, N);
   end Draw;

   overriding procedure HandleEvent (V : in out TOutline; E : in out TEvent) is
      Rows : constant RowVectors.Vector := VisibleRows (V);
      N    : constant Natural := Natural (Rows.Length);

      procedure MoveTo (I : Integer) is
      begin
         V.Focused := Integer'Max (1, Integer'Min (N, I));
      end MoveTo;
   begin
      if N = 0 then
         return;
      end if;
      MoveTo (V.Focused);

      if E.What in evMouseMove | evMouseUp and then V.Dragging then
         MoveTo (ScrollBarTarget
                   (Integer'Max (1, Integer'Min (E.Y, V.Height - 2)),
                    V.Height, V.Focused, N));
         V.Dragging := E.What /= evMouseUp;
      elsif E.What = evMouseWheel then
         WheelScroll (E.Wheel, V.Height, N, V.Focused, V.TopItem);
      elsif E.What = evMouseDown then
         if E.X = V.Width - 1 then
            --  the arrows move one row; the rest of the bar jumps and drags
            MoveTo (ScrollBarTarget (E.Y, V.Height, V.Focused, N));
            V.Dragging := E.Y in 1 .. V.Height - 2;
         elsif V.TopItem + E.Y <= N then
            MoveTo (V.TopItem + E.Y);
            declare
               Row    : constant TRow := Rows (V.Focused);
               Column : constant Natural := 1 + 2 * Row.Depth;   --  the mark
            begin
               if E.X in Column .. Column + 1 and then HasChildren (Row.Node)
               then
                  Expand (Row.Node, not Row.Node.Expanded);
               end if;
            end;
         end if;
      elsif E.What = evKeyDown and then not E.Alt then
         declare
            Row  : constant TRow := Rows (V.Focused);
            Open : constant Boolean :=
              HasChildren (Row.Node) and then Row.Node.Expanded;
         begin
            case E.KeyCode is
               when kbUp   => MoveTo (V.Focused - 1);
               when kbDown => MoveTo (V.Focused + 1);
               when kbPgUp => MoveTo (V.Focused - V.Height);
               when kbPgDn => MoveTo (V.Focused + V.Height);
               when kbHome => MoveTo (1);
               when kbEnd  => MoveTo (N);
               when kbRight =>
                  if Open then
                     MoveTo (V.Focused + 1);      --  first child
                  else
                     Expand (Row.Node);
                  end if;
               when kbLeft =>
                  if Open then
                     Expand (Row.Node, False);
                  elsif Row.Parent > 0 then
                     MoveTo (Row.Parent);
                  end if;
               when kbEnter =>
                  if not HasChildren (Row.Node) then
                     return;
                  end if;
                  Expand (Row.Node, not Row.Node.Expanded);
               when kbChar =>
                  if E.CharCode = '+' then
                     Expand (Row.Node);
                  elsif E.CharCode = '-' then
                     Expand (Row.Node, False);
                  else
                     return;
                  end if;
               when others => return;
            end case;
         end;
      else
         return;
      end if;
      Scroll (V);
      E.What := evNothing;
   end HandleEvent;

   overriding function Selectable (V : TOutline) return Boolean is
      pragma Unreferenced (V);
   begin
      return True;
   end Selectable;

   procedure Free_Tree (Node : in out PNode) is
      procedure Free is new Ada.Unchecked_Deallocation (TNode, PNode);
   begin
      for Child of Node.Children loop
         Free_Tree (Child);
      end loop;
      Free (Node);
   end Free_Tree;

   overriding procedure Done (V : in out TOutline) is
   begin
      for Root of V.Roots loop
         Free_Tree (Root);
      end loop;
      V.Roots.Clear;
   end Done;

   function NewOutline (X, Y : Integer; Width, Height : Positive)
     return POutline is
   begin
      return V : constant POutline := new TOutline'
        (TView with Roots => NodeVectors.Empty_Vector,
         Focused => 1, TopItem => 1, Dragging => False)
      do
         V.SetBounds (X, Y, Width, Height);
      end return;
   end NewOutline;

   procedure AddRoot (V : in out TOutline'Class; Node : not null PNode) is
      Hold : Locking.Guard (Changes => True);
   begin
      V.Roots.Append (Node);
   end AddRoot;

   function FocusedNode (V : TOutline'Class) return PNode is
      Hold : Locking.Guard (Changes => False);
      Rows : constant RowVectors.Vector := VisibleRows (V);
   begin
      if Rows.Is_Empty then
         return null;
      end if;
      return Rows (Positive'Min (V.Focused, Positive (Rows.Length))).Node;
   end FocusedNode;

end Outline;
