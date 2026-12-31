package body Color_Dialogs is

   --  Background of each area in the classic colors.
   Area_Of : constant array (1 .. 4) of TColor :=
     (LightGray, Blue, Cyan, Green);

   --  Backgrounds offered.
   Offered : constant array (1 .. 8) of TColor :=
     (Black, Blue, Green, Cyan, Red, Magenta, Brown, LightGray);

   --  Gives every text drawn on Area the background Back, keeping it visible.
   procedure Set_Area (Palette : in out TPalette; Area, Back : TColor) is
   begin
      for Fg in TColor loop
         declare
            Text : constant TColor :=
              (if Back in Black | Blue | Red | Magenta
                 and then Fg in Black | Blue | DarkGray | Red
               then (if Fg = Red then Yellow else LightGray)
               elsif Back = LightGray
                 and then Fg in White | LightGray | Yellow | LightCyan
               then (if Fg = Yellow then Red else Black)
               elsif Fg = Back then (if Back = Black then LightGray else Black)
               else Fg);
         begin
            if Fg = FillColor and then Area in Green | Blue then
               Palette (Fg, Area) :=
                 ((if Back = LightGray then Black else White), Back);
            elsif Fg = ShadowColor and then Area = LightGray then
               Palette (Fg, Area) :=
                 ((if Back = Black then DarkGray else Black), Back);
            else
               Palette (Fg, Area) := (Text, Back);
            end if;
         end;
      end loop;
   end Set_Area;

   function MakePalette (Theme : TTheme) return TPalette is
      Result : TPalette := ClassicPalette;
   begin
      case Theme is
         when thClassic => null;
         when thDark =>
            Set_Area (Result, LightGray, Black);
            Set_Area (Result, Cyan, Black);
            --  only the desktop goes black: the fields stay blue, to be seen
            Result (LightGray, Blue) := (DarkGray, Black);
            --  the focused item stands out on the dark background
            for Fg in TColor loop
               Result (Fg, Green) := (Black, Cyan);
            end loop;
         when thMonochrome =>
            for Fg in TColor loop
               for Bg in TColor loop
                  Result (Fg, Bg) :=
                    --  Consoles have no bright backgrounds, so what stands out
                    --  is in reverse: the selection, and shortcut letters in
                    --  reverse of what is around them.
                    (if Fg in Red | LightRed | Yellow
                       and then Bg in LightGray | Cyan
                     then (White, Black)
                     elsif Fg in Red | LightRed | Yellow and then Bg = Green
                     then (Black, LightGray)
                     elsif Fg = FillColor and then Bg = Blue
                     then (Black, LightGray)
                     elsif Bg = Green then (White, Black)
                     elsif Bg = LightGray and then Fg in White | DarkGray
                     then (Fg, LightGray)
                     elsif Bg in LightGray | Cyan | White
                     then (Black, LightGray)
                     elsif Fg in White | Yellow | LightGreen | LightCyan
                     then (White, Black)
                     else (LightGray, Black));
               end loop;
            end loop;
      end case;
      return Result;
   end MakePalette;

   function NewColorDialog return PColorDialog is
      Names, Areas, Colors : StringVectors.Vector;
   begin
      Names.Append ("~C~lassic");
      Names.Append ("~D~ark");
      Names.Append ("~M~onochrome");
      Areas.Append ("Windows, menus");
      Areas.Append ("Desktop, fields");
      Areas.Append ("Lists");
      Areas.Append ("Selection");
      Colors.Append ("Black");
      Colors.Append ("Blue");
      Colors.Append ("Green");
      Colors.Append ("Cyan");
      Colors.Append ("Red");
      Colors.Append ("Magenta");
      Colors.Append ("Brown");
      Colors.Append ("Light gray");
      return D : constant PColorDialog := new TColorDialog do
         D.SetBounds (12, 3, 56, 16);
         D.SetTitle ("Colors");
         D.SetFlags ((wfMove | wfClose => True, others => False));
         D.Before := GetPalette;
         D.Themes := NewRadioButtons (3, 3, 18, Names);
         D.Areas := NewListBox (3, 8, 22, 4, Areas);
         D.Colors := NewListBox (30, 3, 22, 9, Colors);
         D.Insert (D.Themes);
         D.Insert (NewLabel (3, 2, "~T~heme", D.Themes));
         D.Insert (D.Areas);
         D.Insert (NewLabel (3, 7, "~A~rea", D.Areas));
         D.Insert (D.Colors);
         D.Insert (NewLabel (30, 2, "~B~ackground", D.Colors));
         D.Insert (NewButton (15, 13, "O~K~", cmOK, IsDefault => True));
         D.Insert (NewButton (31, 13, "Ca~n~cel", cmCancel));
      end return;
   end NewColorDialog;

   overriding procedure HandleEvent (D : in out TColorDialog;
                                     E : in out TEvent) is
      Palette : TPalette;
   begin
      TDialog (D).HandleEvent (E);
      if D.Themes.Selected /= D.Seen_Theme then
         D.Seen_Theme := D.Themes.Selected;
         SetPalette (MakePalette (TTheme'Val (D.Seen_Theme - 1)));
      end if;
      if D.Areas.FocusedItem /= D.Seen_Area then
         --  only shows the color of the area; nothing changes
         D.Seen_Area := D.Areas.FocusedItem;
      elsif D.Colors.FocusedItem /= D.Seen_Color then
         D.Seen_Color := D.Colors.FocusedItem;
         Palette := GetPalette;
         Set_Area (Palette, Area_Of (D.Seen_Area), Offered (D.Seen_Color));
         SetPalette (Palette);
      end if;
   end HandleEvent;

   overriding function Valid (D : in out TColorDialog; Command : Natural)
     return Boolean is
   begin
      if Command not in cmOK | cmYes then
         SetPalette (D.Before);
      end if;
      return True;
   end Valid;

end Color_Dialogs;
