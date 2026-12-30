--  TColorDialog: chooses a color theme and the background of the main areas.
--  The colors themselves are changed with Views.SetPalette.
with Dialogs; use Dialogs;
with Drivers; use Drivers;
with Views;   use Views;

package Color_Dialogs is

   --  Themes of MakePalette.
   type TTheme is (thClassic, thDark, thMonochrome);

   --  The colors of a theme.
   function MakePalette (Theme : TTheme) return TPalette;

   --  A dialog with the themes, the areas and the colors.  Changes show at
   --  once; Cancel brings back the colors it started with.
   type TColorDialog is new TDialog with private;

   --  Reference to a color dialog.
   type PColorDialog is access all TColorDialog'Class;

   --  Creates the dialog; run it with App.ExecView.
   function NewColorDialog return PColorDialog;

   --  Applies what is chosen as it is chosen.
   overriding procedure HandleEvent (D : in out TColorDialog;
                                     E : in out TEvent);

   --  Undoes the changes when the dialog is cancelled.
   overriding function Valid (D : in out TColorDialog; Command : Natural)
     return Boolean;

private

   type TColorDialog is new TDialog with record
      Themes      : PRadioButtons;
      Areas       : PListBox;
      Colors      : PListBox;
      Before      : TPalette;        --  to cancel
      Seen_Theme  : Natural := 1;
      Seen_Area   : Natural := 1;
      Seen_Color  : Natural := 1;
   end record;

end Color_Dialogs;
