#!/bin/sh
# Rebuild the .mem files from the .S files. Needs the RISC-V GNU toolchain.
cd "$(dirname "$0")" || exit 1
P=riscv64-unknown-elf-
O=$(mktemp -d)
for t in core_timer core_fixes; do
    ${P}gcc -march=rv32imafd_zicsr -mabi=ilp32d -nostdlib -Wl,-Ttext=0 -Wl,--no-relax -o "$O/$t.elf" $t.S &&
    ${P}objcopy -O verilog --verilog-data-width=4 -j .text "$O/$t.elf" $t.mem || exit 1
    [ -n "$1" ] && ${P}objdump -d -M no-aliases "$O/$t.elf" > "$1/$t.dis"
done
exit 0
