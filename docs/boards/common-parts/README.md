# Common parts

[System map](..) / **Common parts**

![Common parts board](board.drawio.svg)

**Purpose:** explain once the small circuits that appear again and again inside the core.

| Part | What it does | Code | Used in |
| --- | --- | --- | --- |
| 2-way selector | `sel` chooses one of two inputs | [`mux2.sv`](../../../src/datapath/mux2.sv) | Fetch, decode, execute |
| 4-way selector | `sel` chooses one of four inputs | [`mux4.sv`](../../../src/datapath/mux4.sv) | Execute, memory, write back |
| Pipeline register | Holds the values between two stages. **Stall** keeps the old value. **Flush** clears it, except in the last register, which has no flush | Four `*_obuffer.sv` files, for example [`execute_obuffer.sv`](../../../src/datapath/execute/execute_obuffer.sv) | Between all stages |

## Status

| | |
| --- | --- |
| Code | Inherited, unchanged |
| Simulation | No separate test. They run as part of the [full core](../hardware/processor-core) |
| Board | Not run |
