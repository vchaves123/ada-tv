# Background work: a screen that never freezes

The interface must keep working while a program is busy: text keeps scrolling, menus open
and keys are read.  Where Turbo Vision has an answer (`TTerminal`, `Idle`) ada-tv follows
it: **the interface has its own task**, and the program takes commands from a queue.

## How it works

`Run` starts an interface task, the only one that reads the keyboard and draws.  The task
that called `Run` runs `OnCommand`.

| Declaration | Use |
|---|---|
| `TApplication.Idle` | periodic work, called by the interface task about every 100 ms |
| `PostCommand` | any task sends a command to `Run` or to the open dialog |
| `Lock`, `Unlock` | a handler changes views that are already on screen |
| `Terminals.TTerminal` | output that follows the end; `Write`, `WriteLine`, `Clear` from any task |

`Insert` of a window, `ExecView` and a dialog not yet shown need no `Lock`, so most
programs did not change.

### Decision to review: the lock

This is the part that changes how a program is written, and it was chosen without the
author's review.

- **Chosen:** interface task plus `Lock`/`Unlock`.  Menus work while a handler is busy.
  A handler that changes a visible view without the lock can show a half made change.
- **Rejected:** one task as before, with a helper redrawing only the terminals while a
  handler runs.  No change for programs, but menus and keys would wait.

A `Lock` left behind is dropped when the handler returns, so it cannot freeze the screen
for good.  Procedures that change views now take the lock by themselves
([locking accessors](locking-accessors.md)).

## Differences from Turbo Vision

- `Idle` is not called in a busy loop: the program sleeps until an event or the 100 ms
  tick, so it uses almost no CPU.
- `PostCommand`, `Lock` and writing from tasks do not exist there, which had no threads.
- A terminal follows the last line only while the user has not scrolled up.
- `Write` takes `TTerminal'Class` and does nothing on a disposed terminal, so a task that
  outlives its window is harmless.

## Tested

On Linux (AlmaLinux 9.9) and NetBSD 11.1, in tmux: scrolling with a menu or a dialog
open, a scrolled up position kept, a busy handler, and the program ending while a task
still writes.  On the NetBSD VGA console the demo was used, but not these cases.
