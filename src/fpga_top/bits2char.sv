`ifdef VERILATOR
    `include "src/fpga_top/fpga_typedef_pkg.sv"
`endif

import fpga_typedef_pkg::*;
module bits2char (
    input   logic [3:0] in,
    input   logic       hex,
    output  logic [7:0] cgram_o
);

    always_comb begin
        case (char_t'({hex, in}))
            CH_0:       cgram_o = 8'b0011_0000; 
            CH_1:       cgram_o = 8'b0011_0001; 
            CH_2:       cgram_o = 8'b0011_0010; 
            CH_3:       cgram_o = 8'b0011_0011; 
            CH_4:       cgram_o = 8'b0011_0100; 
            CH_5:       cgram_o = 8'b0011_0101; 
            CH_6:       cgram_o = 8'b0011_0110; 
            CH_7:       cgram_o = 8'b0011_0111;
            CH_8:       cgram_o = 8'b0011_1000;
            CH_9:       cgram_o = 8'b0011_1001;
            CH_A:       cgram_o = 8'b0100_0001;
            CH_B:       cgram_o = 8'b0100_0010;
            CH_C:       cgram_o = 8'b0100_0011;
            CH_D:       cgram_o = 8'b0100_0100;
            CH_E:       cgram_o = 8'b0100_0101;
            CH_F:       cgram_o = 8'b0100_0110;
            CH_G:       cgram_o = 8'b0100_0111;
            CH_I:       cgram_o = 8'b0100_1001;
            CH_L:       cgram_o = 8'b0100_1100;
            CH_M:       cgram_o = 8'b0100_1101;
            CH_N:       cgram_o = 8'b0100_1110;
            CH_O:       cgram_o = 8'b0100_1111;
            CH_P:       cgram_o = 8'b0101_0000;
            CH_R:       cgram_o = 8'b0101_0010;
            CH_S:       cgram_o = 8'b0101_0011;
            CH_T:       cgram_o = 8'b0101_0100;
            CH_U:       cgram_o = 8'b0101_0101;
            CH_Z:       cgram_o = 8'b0101_1010;
            CH_BLANK:   cgram_o = 8'b0010_0000;
            CH_COLON:   cgram_o = 8'b0011_1010;
            CH_SLASH:   cgram_o = 8'b0010_1111;
            CH_NEWLINE: cgram_o = 8'b0000_1010;
            default:    cgram_o = 8'b0010_0000;
        endcase
    end
endmodule
