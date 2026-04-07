# # Makefile

# # defaults
# SIM ?= questa
# TOPLEVEL_LANG ?= verilog
# WAVES = 1

# # Interfaces
# VERILOG_SOURCES += src/interface/axi_interface.sv

# # AXI Master Read
# VERILOG_SOURCES += src/non_isa/memory_unit/axi_read_block/axi_read_typedef.sv src/non_isa/memory_unit/axi_read_block/axi_read_comb.sv src/non_isa/memory_unit/axi_read_block/axi_read_fsm.sv src/non_isa/memory_unit/axi_read_block/axi_read_top.sv

# # AXI Master Write
# VERILOG_SOURCES += src/non_isa/memory_unit/axi_write_block/axi_write_typedef.sv src/non_isa/memory_unit/axi_write_block/axi_write_comb.sv src/non_isa/memory_unit/axi_write_block/axi_write_fsm.sv src/non_isa/memory_unit/axi_write_block/axi_write_top.sv

# # Memory Unit
# VERILOG_SOURCES += src/non_isa/memory_unit/load_buffer.sv src/non_isa/memory_unit/store_buffer.sv src/non_isa/memory_unit/memory_unit.sv 

# # Basic blocks
# VERILOG_SOURCES += src/datapath/mux2.sv src/datapath/mux4.sv 

# # Control blocks
# VERILOG_SOURCES += src/control/decode/control.sv src/control/hazard_unit.sv src/datapath/forwarding_unit.sv

# # Fetch block
# VERILOG_SOURCES += src/datapath/fetch/fetch_obuffer.sv src/datapath/fetch/program_counter.sv src/stages/fetch_top.sv

# # Decode block
# VERILOG_SOURCES += src/datapath/decode/splitter.sv src/datapath/decode/extend.sv src/datapath/decode/regfile.sv src/datapath/decode/decode_obuffer.sv src/stages/decode_top.sv

# # Execute block
# VERILOG_SOURCES += src/datapath/execute/alu.sv src/datapath/execute/execute_obuffer.sv src/stages/execute_top.sv

# # Memory block
# VERILOG_SOURCES += src/datapath/memory/memory_obuffer.sv src/stages/memory_top.sv


N ?= 8
LEVEL ?= WARN

.PHONY: copy-sim-files I M F D privilege relevant all

check-defaults:
	echo $(N) $(LEVEL)


copy-sim-files:
	clear
	rm -r  ./src ./include
	cp -rfL /home/patrick/Development/Digital/rv32g/src .
	cp -rfL /home/patrick/Development/Digital/rv32g/include .


I: copy-sim-files
	CORES=$(N) COCOTB_LOG_LEVEL=$(LEVEL) time riscof run --suite=./riscv-arch-test/riscv-test-suite/rv32i_m/I --env=./riscv-arch-test/riscv-test-suite/env || true
	cp riscof_work/report.html reports/I_report.html


M: copy-sim-files
	CORES=$(N) COCOTB_LOG_LEVEL=$(LEVEL) time riscof run --suite=./riscv-arch-test/riscv-test-suite/rv32i_m/M --env=./riscv-arch-test/riscv-test-suite/env || true
	cp riscof_work/report.html reports/M_report.html


F: copy-sim-files
	CORES=$(N) COCOTB_LOG_LEVEL=$(LEVEL) time riscof run --suite=./riscv-arch-test/riscv-test-suite/rv32i_m/F --env=./riscv-arch-test/riscv-test-suite/env || true
	cp riscof_work/report.html reports/F_report.html


D: copy-sim-files
	CORES=$(N) COCOTB_LOG_LEVEL=$(LEVEL) time riscof run --suite=./riscv-arch-test/riscv-test-suite/rv32i_m/D --env=./riscv-arch-test/riscv-test-suite/env || true
	cp riscof_work/report.html reports/D_report.html


privilege: copy-sim-files
	CORES=$(N) COCOTB_LOG_LEVEL=$(LEVEL) time riscof run --suite=./riscv-arch-test/riscv-test-suite/rv32i_m/privilege --env=./riscv-arch-test/riscv-test-suite/env || true
	cp riscof_work/report.html reports/privilege_report.html


relevant: I M privilege


all: copy-sim-files
	CORES=$(N) COCOTB_LOG_LEVEL=$(LEVEL) time riscof run --suite=./riscv-arch-test/riscv-test-suite/rv32i_m --env=./riscv-arch-test/riscv-test-suite/env || true
	cp riscof_work/report.html reports/all_report.html


generate_report:
	CORES=$(N) COCOTB_LOG_LEVEL=$(LEVEL) time riscof run --suite=./riscv-arch-test/riscv-test-suite/rv32i_m --env=./riscv-arch-test/riscv-test-suite/env

