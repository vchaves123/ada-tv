--  Help topics, shown by F1 in a window with the list of topics and the text.
--
--  Register the topics at start and give views their topic with
--  Views.SetHelpCtx; F1 opens the topic of the focused view.
with Dialogs; use Dialogs;
with Drivers; use Drivers;

package Help is

   --  Adds or replaces a topic.  Lines are separated by line feeds; they are
   --  not wrapped.
   procedure Register (Topic : Positive; Title, Text : Wide_Wide_String);

   --  True if some topic was registered.
   function Available return Boolean;

   --  THelpWindow: the dialog that shows Topic, or the first one.
   type THelpWindow is new TDialog with private;

   --  Reference to a help window.
   type PHelpWindow is access all THelpWindow'Class;

   --  Creates a help window; run it with App.ExecView.  Null without topics.
   function NewHelpWindow (Topic : Natural := 0) return PHelpWindow;

   --  Shows the text of the topic chosen in the list.
   overriding procedure HandleEvent (D : in out THelpWindow; E : in out TEvent);

   --  Disposes the controls.
   overriding procedure Done (D : in out THelpWindow);

private

   type THelpParts;
   type Parts_Access is access THelpParts;

   type THelpWindow is new TDialog with record
      Parts : Parts_Access;
   end record;

end Help;
