# Roadmap: the Turbo Vision objects

What ada-tv has and lacks compared with Turbo Vision.  The list of the original objects is
from memory of the Borland library and still has to be checked against its documentation.

## Done

`TView`, `TGroup`, `TWindow`, `TDialog`, `TDeskTop`, `TApplication`,
`TStaticText`, `TButton`, `TInputLine`, `TCluster`, `TCheckBoxes`, `TRadioButtons`,
`TListBox` (with multiple selection, our addition), `TOutline`, `TNode`, `TMenuBar` (with
submenus and separators), `TStatusLine`, `TProgressBar` (our addition),
`MessageBox`, `InputBox`, `TLabel`, `TParamText`, `TSortedListBox`, `TMultiCheckBoxes`,
`THistory`, `TValidator` with its filter, range, lookup, string lookup and picture kinds,
`TScrollBar`, `TScroller`, `TEditor`, `TMemo`, `TFileEditor`, `TEditWindow`, `TFileDialog`,
`TChDirDialog`, `TMenuPopup`, `THelpWindow`, `TColorDialog`, command enabling.

Present only as part of another object: `TFrame`, `TBackground`, `TMenuView`, `TMenuBox`,
`TListViewer`, `TOutlineViewer`, `TProgram`, `TIndicator` (the edit window shows the
position), and the parts of the file dialogs (`TFileList`, `TDirListBox`, `TFileInfoPane`).

## Simpler than the original

- Picture validator: no optional groups or alternatives.
- History: not saved between runs.
- Help: topics registered by the program, no help files or cross references.
- Colors: themes and the background of each area, not a palette per control.
- Editor: no search and replace; selection with Ctrl+B or the mouse.

## To do

- A clock view (in Turbo Vision it was a demo gadget, `TClockView`).
- Search and replace in the editor.
- Texts that can be translated.

## Not planned

`TObject`, `TPoint`, `TRect`, the collections and the streams: Ada has its own.
