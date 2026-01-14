`ifdef VERILATOR
    `include "src/fpga_top/fpga_typedef.sv"
`endif

import fpga_typedef_pkg::*;
module bits2char (
    input   logic [3:0] in,
    input   logic       hex,
    output  logic [7:0] cgram_o
);

    always_comb begin
        if (char_t'({hex, in})) begin
            case (in)
                HEX_0:      cgram_o = 8'b0011_0000; 
                HEX_1:      cgram_o = 8'b0011_0001; 
                HEX_2:      cgram_o = 8'b0011_0010; 
                HEX_3:      cgram_o = 8'b0011_0011; 
                HEX_4:      cgram_o = 8'b0011_0100; 
                HEX_5:      cgram_o = 8'b0011_0101; 
                HEX_6:      cgram_o = 8'b0011_0110; 
                HEX_7:      cgram_o = 8'b0011_0111;
                HEX_8:      cgram_o = 8'b0011_1000;
                HEX_9:      cgram_o = 8'b0011_1001;
                HEX_A:      cgram_o = 8'b0100_0001;
                HEX_B:      cgram_o = 8'b0100_0010;
                HEX_C:      cgram_o = 8'b0100_0011;
                HEX_D:      cgram_o = 8'b0100_0100;
                HEX_E:      cgram_o = 8'b0100_0101;
                HEX_F:      cgram_o = 8'b0100_0110;
                CHAR_G:     cgram_o = 8'b0100_0111;
                CHAR_I:     cgram_o = 8'b0100_1001;
                CHAR_L:     cgram_o = 8'b0100_1100;
                CHAR_M:     cgram_o = 8'b0100_1101;
                CHAR_R:     cgram_o = 8'b0101_0010;
                CHAR_S:     cgram_o = 8'b0101_0011;
                CHAR_T:     cgram_o = 8'b0101_0100;
                CHAR_U:     cgram_o = 8'b0101_0101;
                CHAR_V:     cgram_o = 8'b0101_0110;
                CHAR_BLANK: cgram_o = 8'b0010_0000;
                CHAR_COLON: cgram_o = 8'b0011_1010;
                default: cgram_o = 8'b0010_0000;
            endcase
        end
    end
endmodule
