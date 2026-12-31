# Shell

[System map](../..) / [Programs](..) / **Shell**

![Shell board](board.drawio.svg)

**Purpose:** let a person see and control the running processes from a text terminal. This is the live demo of the final defense.

## Status

| | |
| --- | --- |
| Code | Not started. It will go in [`sw/programs/`](../../../../sw/programs) |
| Simulation | Not run |
| Board | Not run |

## What it must do

| Action | Command name |
| --- | --- |
| List the processes by ID | Not decided |
| Start a process | Not decided |
| End a process | Not decided |

## Needs first

- A UART that can send **and** receive. The inherited [`uart.c`](../../../../benchmarks/uart/uart.c) only sends.
- The [kernel](../../kernel) services that list, create and end processes.

HDMI and keyboard are not decided. The shell does not need them, because it works from a computer over USB.
