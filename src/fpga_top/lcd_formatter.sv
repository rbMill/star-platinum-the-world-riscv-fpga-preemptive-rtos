`ifdef VERILATOR
    `include "src/fpga_top/fpga_typedef.sv"
    `include "src/fpga_top/bits2char.sv"
`endif

import fpga_typedef_pkg::*;
module lcd_formatter (
    input   logic           rst,
    input   logic           clk,
    input   timer_flags_t   timer_flags_i,
    input   logic [63:0]    string_i,
    input   logic [15:0]    hex_char_i,
    input   logic           isLine1_i,
    input   logic           command_done_i,
    output  command_t       command_o,
    output  logic [7:0]     data_o,
    output  logic           rst_command_subfsm_o,
    output  logic           format_done_o
);

    character_state_t character_state;
    character_state_t next_character_state;

    // CURRENT CHARACTER STATE
    always_ff @( posedge clk or posedge rst ) begin
        if (rst) begin
            character_state <= DS_SET_ADDR;
        end
        else begin
            character_state <= next_character_state;
        end
    end

    // NEXT CHARACTER STATE
    always_comb begin : NEXT_CHARACTER_STATE

        next_character_state = character_state;

        if (command_done_i)
            next_character_state = character_state_t'((int'(character_state) + 1) % 17);
    end

    // BITS2CHAR INPUT FORMATTING
    logic [3:0] bits;
    logic       hex;
    always_comb begin
        if (character_state != DS_SET_ADDR) begin
            bits    = string_i[4*(int'(character_state)) - 1 -: 4];
            hex     = hex_char_i[int'(character_state) - 1]; 
        end
        else begin
            bits    = 0;
            hex     = 1; 
        end
    end

    logic [7:0] cgram_o;
    // CONVERTS BITS TO CGRAM CODE
    bits2char conv (.in(bits), .hex, .cgram_o);

    // OUTPUT LOGIC FOR FORMAT DONE SIGNAL
    always_comb begin
        format_done_o = (character_state == DS0 && next_character_state == DS_SET_ADDR);
    end

    // DATA_O OUTPUT LOGIC
    always_comb begin
        if (character_state == DS_SET_ADDR)
            data_o = isLine1_i ? 8'h00 : 8'h40;
        else
            data_o = cgram_o;
    end

    // COMMAND_O OUTPUT LOGIC
    always_comb begin
        if (character_state == DS_SET_ADDR)
            command_o = DDRAM_ADDRESS;
        else
            command_o = WRITE_DATA;
    end

    // RESET COMMAND SUBFSM OUTPUT LOGIC
    always_comb begin 
        rst_command_subfsm_o = (timer_flags_i.low_enable && character_state != next_character_state);
    end

endmodule
