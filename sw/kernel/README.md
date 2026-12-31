# Kernel code

**Status: not started.** The plan is on the [kernel board](../../docs/boards/kernel).

| Part | What it does | State |
| --- | --- | --- |
| Boot code | Sets the stack, the trap address and the first alarm, then starts the first process | Not started |
| [Timer handler](../../docs/boards/kernel/timer-handler) | Saves one process and restores the next | Not started |
| [Scheduler](../../docs/boards/kernel/scheduler) | Chooses the next process | Not started |
| Process services | Create, list and end processes | Not started |
| UART driver | Reads and writes text | Not started |

The boot code belongs here, because it prepares the kernel.

**Rules**

- Start commit messages with `kernel:`.
- If a file starts from someone else's code, keep its license header and add it to [NOTICE.md](../../NOTICE.md).
- Do not commit compiled files. Save test logs in [`results/`](../../results).
