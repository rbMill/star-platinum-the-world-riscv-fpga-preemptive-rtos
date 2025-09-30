# Modified Harvard RV32G Pipelined Processor

This is a repository for the development of a RISC-V microprocessor following a Von Neumann architecture with the use of a unified arithmetic logic unit and floating point unit.

## Prerequisites

1. VirtualBox
2. Fedora Linux ISO [Fedora Workstation](https://fedoraproject.org/workstation/download)
3. Visual Studio Code
    * Extensions:
        1. [Verilog-HDL/SystemVerilog/Bluespec SystemVerilog](https://marketplace.visualstudio.com/items?itemName=mshr-h.VerilogHDL)
        2. [C/C++ Extension Pack](https://marketplace.visualstudio.com/items?itemName=ms-vscode.cpptools-extension-pack)
4. Verilog Simulator
    * Fedora/Linux - Verilator `sudo dnf install verilator`
    * Windows - Icarus Verilog
        - Install directory: `C:\iverilog`

## Installing Fedora on a virtual machine

* VirtualBox [https://itsfoss.com/install-fedora-in-virtualbox/](https://itsfoss.com/install-fedora-in-virtualbox)

## Specifications

1. RV32I - 32-bit integer instructions
2. M - integer multiplication instructions
3. A - atomic instructions
4. F - single-precision floating point (32-bit)
5. D - double-precision floating point (64-bit)
6. Zicsr - Control and Status registers
7. Zifence - FENCE instruction

## Interfaces

1. UART
2. SPI
3. I2C
