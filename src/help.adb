with Ada.Containers.Ordered_Maps;
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with Ada.Unchecked_Deallocation;
with Locking;
with Scrollers; use Scrollers;
with Views;     use Views;

package body Help is

   type TTopic is record
      Title, Text : Unbounded_Wide_Wide_String;
   end record;

   package Topic_Maps is new Ada.Containers.Ordered_Maps (Positive, TTopic);
   Topics : Topic_Maps.Map;

   type THelpParts is record
      List  : PListBox;
      Body_Text : PScroller;
      Shown : Natural := 0;     --  row of the list on screen
   end record;

   procedure Register (Topic : Positive; Title, Text : Wide_Wide_String) is
      Hold : Locking.Guard (Changes => False);
   begin
      Topics.Include (Topic, (To_Unbounded_Wide_Wide_String (Title),
                              To_Unbounded_Wide_Wide_String (Text)));
   end Register;

   function Available return Boolean is
      Hold : Locking.Guard (Changes => False);
   begin
      return not Topics.Is_Empty;
   end Available;

   --  Puts the text of the topic of a row of the list in the scroller.
   procedure Show (Parts : in out THelpParts; Row : Positive) is
      I : Positive := 1;
   begin
      for Topic of Topics loop
         if I = Row then
            declare
               Text  : constant Wide_Wide_String :=
                 To_Wide_Wide_String (Topic.Text);
               First : Positive := Text'First;
            begin
               Parts.Body_Text.Clear;
               for J in Text'Range loop
                  if Text (J) = Wide_Wide_Character'Val (10) then
                     Parts.Body_Text.AddLine (Text (First .. J - 1));
                     First := J + 1;
                  end if;
               end loop;
               Parts.Body_Text.AddLine (Text (First .. Text'Last));
            end;
         end if;
         I := I + 1;
      end loop;
      Parts.Shown := Row;
   end Show;

   function NewHelpWindow (Topic : Natural := 0) return PHelpWindow is
      Titles : StringVectors.Vector;
      Row    : Positive := 1;
      I      : Positive := 1;
   begin
      if not Available then
         return null;
      end if;
      for Position in Topics.Iterate loop
         Titles.Append
           (To_Wide_Wide_String (Topic_Maps.Element (Position).Title));
         if Topic_Maps.Key (Position) = Topic then
            Row := I;
         end if;
         I := I + 1;
      end loop;
      return D : constant PHelpWindow := new THelpWindow do
         declare
            Parts : constant Parts_Access := new THelpParts;
            Down  : constant PScrollBar := NewScrollBar (74, 1, 16);
         begin
            D.SetBounds (2, 1, 76, 19);
            D.SetTitle ("Help");
            D.SetFlags ((wfMove | wfClose => True, others => False));
            Parts.List := NewListBox (1, 1, 22, 16, Titles);
            Parts.Body_Text := NewScroller (24, 1, 50, 16);
            D.Insert (Parts.List);
            D.Insert (Parts.Body_Text);
            D.Insert (Down);
            Parts.Body_Text.SetScrollBars (null, Down);
            Parts.List.FocusItem (Row);
            Show (Parts.all, Row);
            D.Parts := Parts;
         end;
      end return;
   end NewHelpWindow;

   overriding procedure HandleEvent (D : in out THelpWindow; E : in out TEvent)
   is
   begin
      TDialog (D).HandleEvent (E);
      if D.Parts.List.FocusedItem /= D.Parts.Shown
        and then D.Parts.List.FocusedItem > 0
      then
         Show (D.Parts.all, D.Parts.List.FocusedItem);
      end if;
   end HandleEvent;

   overriding procedure Done (D : in out THelpWindow) is
      procedure Free is new Ada.Unchecked_Deallocation
        (THelpParts, Parts_Access);
   begin
      TDialog (D).Done;
      Free (D.Parts);
   end Done;

end Help;
