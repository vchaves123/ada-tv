# Roadmap: the Turbo Vision objects

What ada-tv has and lacks compared with Turbo Vision.  The list of the original objects is
from memory of the Borland library and still has to be checked against its documentation.

## Done

`TView`, `TGroup`, `TWindow` (no resizing), `TDialog`, `TDeskTop`, `TApplication`,
`TStaticText`, `TButton`, `TInputLine`, `TCluster`, `TCheckBoxes`, `TRadioButtons`,
`TListBox` (with multiple selection, our addition), `TOutline`, `TNode`, `TMenuBar` (with
submenus and separators), `TStatusLine`.

Present only as part of another object: `TFrame`, `TBackground`, `TMenuView`, `TMenuBox`,
`TScrollBar`, `TListViewer`, `TOutlineViewer`, `TProgram`.

## To do, in order

1. Done: `TTerminal`, `Idle` and work in tasks (see [the design](design/background-work.md)).
2. `MessageBox` and `InputBox`.
   A progress bar (our addition, not in Turbo Vision) comes with them, updatable
   from tasks so that the screen never freezes.
3. Validators: `TValidator`, `TFilterValidator`, `TRangeValidator`, `TLookupValidator`,
   `TStringLookupValidator`, `TPXPictureValidator`.
4. `TCommandSet`: enable and disable commands for buttons and menus at once.
5. `TFileDialog` and `TChDirDialog` with their parts.
6. A clock view (in Turbo Vision it was a demo gadget, `TClockView`).
7. `TScrollBar` and `TScroller` as separate objects, `TLabel`, `TParamText`,
   `TSortedListBox`, `TMultiCheckBoxes`.
8. `THistory`, palettes, the help viewer, and texts that can be translated.
9. `TEditor`, `TMemo`, `TFileEditor`, `TEditWindow`, `TIndicator`.

## Not planned

`TObject`, `TPoint`, `TRect`, the collections and the streams: Ada has its own.
