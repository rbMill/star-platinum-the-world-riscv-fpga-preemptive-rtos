#!/bin/sh
# Rebuild core_timer.mem from core_timer.S. Needs the RISC-V GNU toolchain.
cd "$(dirname "$0")" || exit 1
P=riscv64-unknown-elf-
O=$(mktemp -d)
${P}gcc -march=rv32imfd_zicsr -mabi=ilp32d -nostdlib -Wl,-Ttext=0 -Wl,--no-relax -o "$O/a.elf" core_timer.S &&
${P}objcopy -O verilog --verilog-data-width=4 -j .text "$O/a.elf" core_timer.mem &&
${P}objdump -d -M no-aliases "$O/a.elf" > "${1:-/dev/null}"
