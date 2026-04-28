# Target names
TARGET  = whetstone.elf
DISASM  = whetstone.dis

# Toolchain
PREFIX  = riscv64-unknown-elf-
CC      = $(PREFIX)gcc
AS      = $(PREFIX)gcc
OBJDUMP = $(PREFIX)objdump

# LoopCount
LCOUNT ?= 1000 

# Flags
ARCH_FLAGS = -march=rv32g_zicntr -mabi=ilp32d -mcmodel=medany
CFLAGS     = $(ARCH_FLAGS) -Wall -O2 -ffreestanding
LDFLAGS    = -DLCOUNT=$(LCOUNT) $(ARCH_FLAGS) -T linker.ld -nostdlib -Wl,-melf32lriscv \
             --specs=nano.specs --specs=nosys.specs \
             -u _printf_float -Wl,--start-group -lc -lm -lgcc -Wl,--end-group

# Files
SRCS_C  = whets.c functions.c
SRCS_S  = crt0.S

# This creates a list: whets.o functions.o crt0.o
OBJS    = $(SRCS_C:.c=.o) $(SRCS_S:.S=.o)
# This creates a list: whets.s functions.s
ASM_OUT = $(SRCS_C:.c=.s)

all: $(TARGET) $(DISASM) $(ASM_OUT)

# Final Link - Only use OBJS (no .S files here)
$(TARGET): $(OBJS)
	$(CC) $(OBJS) $(LDFLAGS) -o $@

$(DISASM): $(TARGET)
	$(OBJDUMP) -D $(TARGET) > $@

%.s: %.c functions.h
	$(CC) $(CFLAGS) -S $< -o $@

%.o: %.c functions.h
	$(CC) $(CFLAGS) -c $< -o $@

%.o: %.S
	$(AS) $(ARCH_FLAGS) -c $< -o $@

clean:
	rm -f *.o *.s $(TARGET) $(DISASM)

.PHONY: all clean