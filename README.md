# Modified Harvard RV32G Pipelined Processor

This is a repository for the development of a RISC-V microprocessor following a Von Neumann architecture with the use of a unified arithmetic logic unit and floating point unit.

## Prerequisites

1. Visual Studio Code
    * Extensions:
        1. [Verilog-HDL/SystemVerilog/Bluespec SystemVerilog](https://marketplace.visualstudio.com/items?itemName=mshr-h.VerilogHDL)
        2. [C/C++ Extension Pack](https://marketplace.visualstudio.com/items?itemName=ms-vscode.cpptools-extension-pack)
2. Verilog Simulator
    * Fedora/Linux - Verilator
        * (Preferred) Installation Instructions: [Installation](https://verilator.org/guide/latest/install.html)
        * Fedora: `sudo dnf install verilator`
    * Windows - Icarus Verilog
        - Install directory: `C:\iverilog`
3. Any waveform viewer (ex. GTKWave, Surfer)
4. RISC-V GNU Toolchain
   * Source code: [Github Repository](https://github.com/riscv-collab/riscv-gnu-toolchain)

## Installing Fedora on a virtual machine 

* VirtualBox [https://itsfoss.com/install-fedora-in-virtualbox/](https://itsfoss.com/install-fedora-in-virtualbox)

## Specifications

### Extensions
1. RV32I - 32-bit integer instructions
2. M - integer multiplication instructions
3. A - atomic instructions
4. F - single-precision floating point (32-bit)
5. D - double-precision floating point (64-bit)
6. Zicsr - Control and Status registers
7. Zifence - FENCE instruction

### Bus

1. AXI
2. APB

### External Interfaces
The external interfaces listed here are specifically tailored for the Atum A3 Nano FPGA Development Board.

1. UART
2. SDRAM (32-bit)
