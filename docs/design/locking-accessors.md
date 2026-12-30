# Procedures that lock by themselves

Implemented and tested in tmux on Linux and NetBSD 11.1.  It follows
[background work](background-work.md): a program changes and reads what is on screen
through procedures, and each one takes the lock itself.

## Rule for programs

On a view that is on screen, **use the procedures, not the record fields**.  The fields stay
public, as in Turbo Vision, but touching them directly is not protected.  Before the view is
shown, anything goes.

`Lock` and `Unlock` remain only to group several changes, so that they appear at once.

## Already there, will lock

| Package | Subprograms |
|---|---|
| Views | `Insert`, `Delete` |
| Dialogs | `GetData`, `SetData`, `Mark`, `Press`, `Selected`, `IsSelected`, `SetSelected` |
| Outline | `AddRoot`, `AddChild`, `GetText`, `HasChildren`, `Expand`, `FocusedNode` |
| Menus | `NewSubMenu`, `NewItem`, `NewSeparator`, `BeginSubMenu`, `EndSubMenu`, `NewStatusKey` |

`App.Insert`, `ExecView` and `TTerminal` already do it.

## New

Names marked "TV" are the ones in Turbo Vision, from memory.

| On | Subprogram | Use |
|---|---|---|
| TWindow | `SetTitle`, `GetTitle` (TV) | window title |
| TStaticText | `SetText`, `GetText` (TV) | text shown |
| TButton | `SetTitle` | label |
| TCluster | `SetMark (Item, Value)` | check, uncheck or choose from the program |
| TListBox | `NewList` (TV) | replace all the items |
| TListBox | `AddItem` | append one item |
| TListBox | `FocusItem` (TV), `FocusedItem` | item under the cursor |
| TListBox | `ItemText`, `ItemCount` | read the items |
| TOutline | `SetText (Node, Text)` | label of a node |

## Where the lock goes

It is in `Locking`, a small package below `Views`, so that
every widget can use it; `App.Lock` and `App.Unlock` work as before.

## Not covered

- Writing a field directly on a view that is on screen.
- A task that outlives the views it changes: it must end before they are disposed of, and
  before the program ends.  Only `TTerminal` is safe after that.
- Moving or resizing a window from the program: there is no such operation today.
