--  MessageBox and InputBox, after the Turbo Vision MsgBox unit.
--
--  Both open a modal dialog in the middle of the desktop, like ExecView: call
--  them from OnCommand or from any task while App.Run is on.
with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;
with App; use App;

package Msg_Box is

   --  One choice in the options of MessageBox: the kind, which names the box,
   --  or a button.
   type TMessageFlag is
     (mbWarning, mbError, mbInformation, mbConfirmation,
      mbYesButton, mbNoButton, mbOKButton, mbCancelButton);

   --  The options of one box; join the constants below with "or".
   type TMessageOptions is array (TMessageFlag) of Boolean;

   --  Titled "Warning".
   mfWarning      : constant TMessageOptions :=
     (mbWarning => True, others => False);
   --  Titled "Error".
   mfError        : constant TMessageOptions :=
     (mbError => True, others => False);
   --  Titled "Information"; also the title when no kind is given.
   mfInformation  : constant TMessageOptions :=
     (mbInformation => True, others => False);
   --  Titled "Confirm".
   mfConfirmation : constant TMessageOptions :=
     (mbConfirmation => True, others => False);

   --  A Yes button, which returns cmYes.
   mfYesButton    : constant TMessageOptions :=
     (mbYesButton => True, others => False);
   --  A No button, which returns cmNo.
   mfNoButton     : constant TMessageOptions :=
     (mbNoButton => True, others => False);
   --  An OK button, which returns cmOK.
   mfOKButton     : constant TMessageOptions :=
     (mbOKButton => True, others => False);
   --  A Cancel button, which returns cmCancel.
   mfCancelButton : constant TMessageOptions :=
     (mbCancelButton => True, others => False);

   --  Yes, No and Cancel buttons.
   mfYesNoCancel  : constant TMessageOptions :=
     (mbYesButton | mbNoButton | mbCancelButton => True, others => False);
   --  OK and Cancel buttons.
   mfOKCancel     : constant TMessageOptions :=
     (mbOKButton | mbCancelButton => True, others => False);

   --  Shows Msg, wrapped to fit, and returns the command of the button chosen.
   --  Line feeds start new lines.  Esc and the close box return cmCancel.  With
   --  no button in Options there is an OK button.
   function MessageBox (Application : in out TApplication'Class;
                        Msg         : Wide_Wide_String;
                        Options     : TMessageOptions := mfOKButton)
                        return Natural;

   --  Asks for one line of text, starting with Value and at most Limit
   --  characters long.  Returns cmOK, with the text in Value, or cmCancel, with
   --  Value unchanged.
   function InputBox (Application : in out TApplication'Class;
                      Title       : Wide_Wide_String;
                      Field       : Wide_Wide_String;
                      Value       : in out Unbounded_Wide_Wide_String;
                      Limit       : Positive := 255) return Natural;

end Msg_Box;
