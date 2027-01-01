--  A text larger than its window, with two scroll bars.
with App;       use App;
with Scrollers; use Scrollers;
with Views;     use Views;

procedure Scroller is
   Application : TApplication;
   Window : constant PWindow := NewWindow (6, 2, 60, 16, "Scroller");
   Text   : constant PScroller := NewScroller (1, 1, 57, 13);
   Down   : constant PScrollBar := NewScrollBar (58, 1, 13);
   Side   : constant PScrollBar := NewScrollBar (1, 14, 57, Vertical => False);

   procedure HandleCommand (Application : in out TApplication'Class;
                            Command     : Natural) is null;
begin
   for I in 1 .. 100 loop
      Text.AddLine ("Line" & Integer'Wide_Wide_Image (I)
                    & " is wider than the window, so it scrolls sideways too.");
   end loop;
   --  the bars are inserted after the scroller
   Window.Insert (Text);
   Window.Insert (Down);
   Window.Insert (Side);
   Text.SetScrollBars (Side, Down);
   Application.Insert (Window);
   Application.StatusLine.NewStatusKey ("~Alt-X~ Exit", cmQuit,
                                        Alt => True, CharCode => 'x');
   Application.Run (HandleCommand'Access);
end Scroller;
