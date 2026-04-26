# Agilex 3 RV32G Build
CC = riscv64-unknown-elf-gcc
OBJCOPY = riscv64-unknown-elf-objcopy

CFLAGS = -march=rv32g -mabi=ilp32d -Os -ffunction-sections -fdata-sections -fno-math-errno --sysroot=/home/matthew/Documents/Capstone/ToolChain/ -ffast-math
LDFLAGS =  -nostartfiles -Wl,--gc-sections
# LDFLAGS =  -nostartfiles -Wl,--gc-sections -specs=nano.specs -lm -lc -lnosys

all: whets.bin

-T:

whets.elf: crt0.s whets.c syscall.c -T linker.ld
	$(CC) $(CFLAGS) $^ -o $@ $(LDFLAGS)

whets.bin: whets.elf
	$(OBJCOPY) -O binary $< $@

clean:
	rm -f *.elf *.bin