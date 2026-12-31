# Demo programs

[System map](../..) / [Programs](..) / **Demo programs**

![Demo programs board](board.drawio.svg)

**Purpose:** give the kernel something to switch between, so that a person can see the programs taking turns. Time goes from left to right.

## Status

| | |
| --- | --- |
| Code | Not started. It will go in [`sw/programs/`](../../../../sw/programs) |
| Simulation | Not run |
| Board | Not run |

The diagram shows two demo programs as an example. The number and what they do are not decided.

## What a good demo program needs

1. **It never gives up the core by itself.** Then only the timer can stop it, which proves preemption.
2. **Its correct result is known,** so that a wrong save or restore is easy to see.
3. **Its progress is visible** in the shell or on an LED.
