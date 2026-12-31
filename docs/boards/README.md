# System map

![System board](board.drawio.svg)

The project has three parts. These pages are only a map: they link to the real code, and no code is copied or moved here.

| Part | What it does | Inherited code | New code |
| --- | --- | --- | --- |
| [**Hardware**](hardware) | Runs instructions and raises the timer interrupt | [`src/`](../../src), [`include/`](../../include) | [`rtl/`](../../rtl) |
| [**Kernel**](kernel) | Saves one process, chooses the next, restores it | None | [`sw/kernel/`](../../sw/kernel) |
| [**Programs**](programs) | The shell and the demo programs | None | [`sw/programs/`](../../sw/programs) |

## One process switch, from bottom to top

1. The timer reaches its alarm value and interrupts the core.
2. The core saves where it stopped and jumps to the timer handler.
3. The handler saves the registers of the running process.
4. The scheduler chooses the next process.
5. The handler restores that process, and the core continues it.

## Status of every block

| Block | Code | Tests |
| --- | --- | --- |
| [Hardware](hardware) | Partly there | See the blocks below |
| [Processor core](hardware/processor-core) | Inherited, three files changed | Partly passed in simulation |
| [Interrupt path](hardware/processor-core/interrupt-path) | Inherited, fixed by our team | Partly passed in simulation |
| [ALU](hardware/processor-core/alu) | Inherited, unchanged | One of four units passed in simulation |
| [Timer](hardware/timer) | Inherited, not connected | Not run |
| [Kernel](kernel) | Not started | Not run |
| [Timer handler](kernel/timer-handler) | Not started | Not run |
| [Scheduler](kernel/scheduler) | Not started | Not run |
| [Programs](programs) | Not started | Not run |
| [Shell](programs/shell) | Not started | Not run |
| [Demo programs](programs/demo-programs) | Not started | Not run |
| [Common parts](common-parts) | Inherited, unchanged | Not run |

Nothing has been tested on the board yet. The full list, with evidence, is the [master checklist](../../results).

## Open decisions

| Decision | Blocks it affects |
| --- | --- |
| Main memory: on-chip only, or also DDR3? | [Hardware](hardware), [Kernel](kernel) |
| HDMI text display: in or out? | [Hardware](hardware), [Shell](programs/shell) |
| Keyboard: in or out? | [Hardware](hardware), [Shell](programs/shell) |
| How many demo programs, and what do they do? | [Demo programs](programs/demo-programs) |
| Shell command names | [Shell](programs/shell) |

## Inside each block folder

| File | Contents |
| --- | --- |
| `README.md` | Purpose, status, and links to the code and tests |
| `board.drawio.svg` | The diagram. GitHub shows it, and draw.io can edit it |
| `schematic.png` | The circuit from Vivado. Added only when someone exports it. None yet |

## How to check or change a diagram

The diagrams were drawn with AI assistance from the code in this repository. **A teammate must check each one.**

1. Open the `board.drawio.svg` file on GitHub and press **Download raw file**.
2. Open [app.diagrams.net](https://app.diagrams.net) and open the downloaded file.
3. Make the change. Keep Times New Roman, black, white and gray.
4. Save it as **Editable Vector Image (.svg)** with the same name, `board.drawio.svg`.
5. In the same GitHub folder, use **Add file > Upload files**. Choose **Create a new branch** and open a pull request.

If GitHub is new to you, send the file to a teammate who can do step 5.

When a block changes, update its page, this table and the [master checklist](../../results) in the same pull request.
