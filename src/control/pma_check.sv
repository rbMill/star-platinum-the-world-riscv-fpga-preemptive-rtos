/*
    MEMSIZE LEGEND:
        000 byte
        001 half
        010 word
        100 ubyte
        101 uhalf
        110 single
        111 double

    Instruction Address Misaligned
        - Misaligned Jump
    Instruction Access Fault:
        - Fetching on the UART Memory Region
    Load Address Misaligned
        - misaligned load
    Load Access Fault:
        - Non-Load-Byte (S or U) Instructions for UART
        - Loading from an unmapped memory address
    Store/AMO Address Misaligned
        - misaligned store / atomic
    Store/AMO Access Fault
        - Non-Store-Byte Instruction for UART
        - Writing on ROM
        - Atomic Instructions on UART or ROM
        - Storing to an unmapped memory address
*/

import excpt_typedefs::*;
module pma_check (
    input   logic        store_i,
    input   logic        load_i,
    input   logic        amo_i,
    input   logic        pc_src_i,
    input   logic [ 2:0] memsize_i,
    input   logic [31:0] mem_addr_i,
    input   logic [31:0] pc_next_i,
    input   logic [31:0] pc_target_i,
    output  excpt_type_t excpt_type_o,
    output  logic        exception_o
);

    `ifdef SYNTHESIS
        localparam START_ROM    = 32'h0000_0000;
        localparam END_ROM      = 32'h0003_FFFF;
        localparam START_SDRAM  = 32'hC000_0000;
        localparam END_SDRAM    = 32'hC3FF_FFFF;
        localparam START_UART   = 32'hF000_0000;
        localparam END_UART     = 32'hF000_0007;
        localparam START_CLINT  = 32'hF800_0000;
        localparam END_CLINT    = 32'hF800_FFFF;
    `else
        localparam ROM_RANGE    = 2**$clog2(16_000_000);
        localparam SDRAM_RANGE  = 2**$clog2(1_000_000);
        localparam UART_RANGE   = 2**$clog2(1_000_000);

        localparam START_ROM    = 32'h00_00_00_00;
        localparam END_ROM      = START_ROM + ROM_RANGE - 1;
        localparam START_SDRAM  = 32'h02_00_00_00;
        localparam END_SDRAM    = START_SDRAM + SDRAM_RANGE - 1;
        localparam START_UART   = 32'h04_00_00_00;
        localparam END_UART     = START_UART + UART_RANGE - 1;
        localparam START_CLINT  = 32'hF800_0000;
        localparam END_CLINT    = 32'hF800_FFFF;
    `endif

    // UART SIGNALS
    logic mem_addr_inside_uart;
    logic pc_inside_uart;
    logic uart_invalid_store;       // Instructions that are not store byte or load byte (signed or unsigned)
    logic uart_invalid_load;       // Instructions that are not store byte or load byte (signed or unsigned)

    // ROM SIGNALS
    logic mem_addr_inside_rom;
    logic pc_inside_rom;
    logic rom_invalid_store;        // Writing to ROM is invalid

    // SDRAM SIGNALS
    logic mem_addr_inside_sdram;
    logic pc_inside_sdram;

    // CLINT SIGNALS
    logic mem_addr_inside_clint;
    logic pc_inside_clint;

    // MISALIGN SIGNAL
    logic misalign_store;
    logic misalign_load;
    logic misalign_pc;

    // LEGAL ADDRESS SIGNAL
    logic legal_addr;

    // ROM CHECKING
    always_comb begin : MEMORY_ADDRESS_INSIDE_ROM
        mem_addr_inside_rom = mem_addr_i inside {[START_ROM : END_ROM]};
    end

    always_comb begin : PC_ADDRESS_INSIDE_ROM
        pc_inside_rom =  pc_next_i   inside {[START_ROM : END_ROM]} | 
                        (pc_target_i inside {[START_ROM : END_ROM]} & pc_src_i);
    end

    always_comb begin : ROM_INVALID_INSTRUCTION
        rom_invalid_store = mem_addr_inside_rom & (store_i | amo_i);
    end

    // UART CHECKING
    always_comb begin : MEMORY_ADDRESS_INSIDE_UART
        mem_addr_inside_uart = mem_addr_i inside {[START_UART : END_UART]};
    end

    always_comb begin : PC_ADDRESS_INSIDE_UART
        pc_inside_uart =  pc_next_i   inside {[START_UART : END_UART]} | 
                         (pc_target_i inside {[START_UART : END_UART]} & pc_src_i);
    end

    always_comb begin : UART_INVALID_LOAD
        uart_invalid_load = mem_addr_inside_uart & ( load_i & (memsize_i !=? 3'bz00));
    end

    always_comb begin : UART_INVALID_STORE
        uart_invalid_store = mem_addr_inside_uart & ( (store_i & (memsize_i !=? 3'bz00)) | amo_i );
    end

    // SDRAM CHECKING
    always_comb begin : MEMORY_ADDRESS_INSIDE_SDRAM
        mem_addr_inside_sdram = mem_addr_i inside {[START_SDRAM : END_SDRAM]};
    end

    always_comb begin : PC_ADDRESS_INSIDE_SDRAM
        pc_inside_sdram =  pc_next_i   inside {[START_SDRAM : END_SDRAM]} | 
                          (pc_target_i inside {[START_SDRAM : END_SDRAM]} & pc_src_i);
    end

    // CLINT CHECKING
    always_comb begin : MEMORY_ADDRESS_INSIDE_CLINT
        mem_addr_inside_clint = mem_addr_i inside {[START_CLINT : END_CLINT]};
    end

    always_comb begin : PC_ADDRESS_INSIDE_CLINT
        pc_inside_clint =  pc_next_i   inside {[START_CLINT : END_CLINT]} | 
                          (pc_target_i inside {[START_CLINT : END_CLINT]} & pc_src_i);
    end

    // MISALIGN CHECKING
    always_comb begin : MISALIGN_LOAD_CHECKING
        casez (memsize_i)
            3'bz01: misalign_load =  mem_addr_i[  0] & load_i;
            3'bz10: misalign_load = |mem_addr_i[1:0] & load_i;
            3'b111: misalign_load = |mem_addr_i[2:0] & load_i;
            default: misalign_load = 0;
        endcase
    end

    always_comb begin : MISALIGN_STORE_CHECKING
        casez (memsize_i)
            3'bz01: misalign_store =  mem_addr_i[  0] & store_i;
            3'bz10: misalign_store = |mem_addr_i[1:0] & store_i;
            3'b111: misalign_store = |mem_addr_i[2:0] & store_i;
            default: misalign_store = 0;
        endcase
    end

    always_comb begin : MISALIGN_PC_CHECKING
        misalign_pc = pc_src_i & |pc_target_i[1:0];
    end

    always_comb begin : LEGAL_ADDRESS_CHECKING
        legal_addr = mem_addr_inside_rom    | mem_addr_inside_sdram | mem_addr_inside_uart | mem_addr_inside_clint | 
                     pc_inside_rom          | pc_inside_sdram;
    end

    always_comb begin : EXCEPTION_TYPE_OUTPUT
        excpt_type_o.misalign_jump  = misalign_pc;
        excpt_type_o.misalign_load  = misalign_load;
        excpt_type_o.misalign_store = misalign_store;

        excpt_type_o.instr_accfault = pc_inside_clint | pc_inside_uart;
        excpt_type_o.load_accfault  = uart_invalid_load | (load_i  & !legal_addr);

        `ifdef SYNTHESIS
            excpt_type_o.store_accfault = uart_invalid_store | (store_i & !legal_addr) | rom_invalid_store;
        `else
            excpt_type_o.store_accfault = uart_invalid_store | (store_i & !legal_addr);
        `endif

    end

    always_comb begin : EXCEPTION_OUTPUT
        exception_o = |excpt_type_o;
    end

endmodule
