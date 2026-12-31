# Scheduler

[System map](../..) / [Kernel](..) / **Scheduler**

![Scheduler board](board.drawio.svg)

**Purpose:** choose which process runs next. It uses round-robin: each process gets one quantum in turn, and after the last one it starts again with the first.

## Status

| | |
| --- | --- |
| Code | Not started. It will go in [`sw/kernel/`](../../../../sw/kernel) |
| Simulation | Not run |
| Board | Not run |

The three processes in the diagram are only an example.

## Not decided yet

- The names of the process states
- What runs when no process is ready
- The length of one quantum

## To test

1. Each process gets its turn in order.
2. A process that has ended is skipped.
3. A new process joins the round.

## To measure

Scheduling jitter: how much the time between two turns changes. Not measured yet.
