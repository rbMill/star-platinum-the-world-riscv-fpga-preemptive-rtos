`ifdef VERILATOR
    `include "src/alu_operators/uni_addsub.sv"
    `include "src/fpga_top/fpga_typedef.sv"
    `include "src/fpga_top/lcd_driver.sv"
    `include "src/fpga_top/debounce.sv"
    `include "src/fpga_top/clockdiv.sv"
`endif

/*

    INPUTS:
        2 Operands  - 64 bit
        1 Ctrl      - 3 bit
        1 Rm        - 3 bit

    OUTPUTS:
        Result      - 64 bit
        Flags       - 3 bit

    LCD = 16x2

    Switches is for Inputs

    Buttons is for which input
        - Center    -> RESULT
        - West      -> OpA      Every press: Shift Left
        - East     -> OpB      Every press: Shift Left
        - North        -> {Ctrl, RM}
        - South      -> View the LCD

    LCD Display (Press Down Button to change the display):
        - Operands in Hex (Default)
        - Ctrl, RM
        - Result and Flags

    Registers Needed:
        - OpA
        - OpB
        - Ctrl, RM
        - Result
        - Center (Toggling)

*/

import fpga_typedef_pkg::*;
module uni_addsub_top #(
    localparam DWIDTH = 64,
    localparam BTN_C = 0,
    localparam BTN_N = 1,
    localparam BTN_E = 2,
    localparam BTN_S = 3,
    localparam BTN_W = 4,
    localparam BTN_RST = 5,
    localparam FPGA_FREQ = 200000,                      // In KHz
    localparam TARG_FREQ = 250,                         // In KHz
    localparam CLK_DIVISOR = 800,
    localparam DEBOUNCE = 250*CLK_DIVISOR
)(
//    input   logic         clk,
    input   logic         SYSCLK_P,
    input   logic         SYSCLK_N,
    input   logic         ext_rst,
    input   logic [7:0]   sw,
    input   logic [4:0]   btn,
    output  logic         lcd_rs,
    output  logic         lcd_rw,
    output  logic         lcd_en,
    inout   wire  [3:0]   lcd_data,
    output  logic [5:0]   led
);
//    logic nclk;
    
    logic clk, nclk;
     // Generates clock from the System Differential Clock
     IBUFDS difclk (
         .I (SYSCLK_P),
         .IB(SYSCLK_N),
         .O (clk)
     );

    logic [BTN_RST:BTN_C] deb_but;
    debounce #(.BUT_NUM(6), .TIME(DEBOUNCE)) 
        deb (.clk(clk), .in({ext_rst, btn}), .out(deb_but));
    
    logic rst;
    always_comb begin
        rst = deb_but[BTN_RST];
    end

    clockdiv #(CLK_DIVISOR) div (.rst(rst), .clk(clk), .nclk(nclk));

    logic [DWIDTH-1:0] op_a;
    always_ff @( posedge nclk or posedge rst) begin : OPA_BUF
        if (rst) begin
            op_a <= 0;
        end
        else if (deb_but[BTN_W]) begin
            op_a <= {(op_a[0 +: 56]), sw};
        end
    end

    logic [DWIDTH-1:0] op_b;
    always_ff @( posedge nclk or posedge rst) begin : OPB_BUF
        if (rst) begin
            op_b <= 0;
        end
        else if (deb_but[BTN_E]) begin
            op_b <= {(op_b[0 +: 56]), sw};
        end
    end

    logic [7:0] rm_ctrl;
    always_ff @( posedge nclk or posedge rst ) begin : RM_CTRL_BUF
        if (rst) begin
            rm_ctrl <= 0;
        end
        else if (deb_but[BTN_N]) begin
            rm_ctrl <= sw;
        end
    end

    logic [1:0] display_count;
    always_ff @( posedge nclk or posedge rst ) begin
        if (rst) begin
            display_count <= 0;
        end
        else if (deb_but[BTN_S]) begin
            display_count <= (display_count + 1) % 3;
        end
    end

    logic [DWIDTH-1:0] result;
    logic [       2:0] flags;
    uni_addsub DUT (.op_a(op_a),
                    .op_b(op_b),
                    .rm(rm_ctrl[6:4]),
                    .ctrl(rm_ctrl[2:0]),
                    .out(result),
                    .uf(flags[2]),
                    .of(flags[1]),
                    .nx(flags[0]));

    logic [63:0]  line1;
    logic [15:0]  hex_char1;
    logic [63:0]  line2;
    logic [15:0]  hex_char2;

    typedef logic [4:0] bit5;     
    /****************************************************/
    /*           START OF FLAG LINE FORMATTING          */
    /****************************************************/
    logic [63:0] flag_line_net;
    logic [63:0] flag_line_reg;
    logic [15:0] flag_hex_char_net;
    logic [15:0] flag_hex_char_reg;
    logic [15:0][4:0] flag_line;
    always_comb begin : FLAG_LINE
        flag_line = '{ bit5'(HEX_F), bit5'(CHAR_L), bit5'(HEX_A), bit5'(CHAR_G), 
                                        bit5'(CHAR_COLON), bit5'(CHAR_BLANK), bit5'(CHAR_BLANK), bit5'(CHAR_BLANK),
                                        bit5'(CHAR_BLANK), bit5'(CHAR_BLANK), bit5'(CHAR_BLANK), bit5'(CHAR_BLANK),
                                        bit5'(CHAR_BLANK), {1'b1, 3'd0, flags[2]}, {1'b1, 3'd0, flags[1]}, {1'b1, 3'd0, flags[0]}}; 
        CharStr2BitStr(flag_line, flag_line_net, flag_hex_char_net);
    end

    always_ff @( posedge nclk or posedge rst ) begin
        if (rst) begin
            flag_line_reg <= 0;
            flag_hex_char_reg <= 0;
        end
        else begin
            flag_line_reg <= flag_line_net;
            flag_hex_char_reg <= flag_hex_char_net;
        end
    end
    /****************************************************/
    /*            END OF FLAG LINE FORMATTING           */
    /****************************************************/

    /****************************************************/
    /*      START OF RM_CTRL / MODE LINE FORMATTING     */
    /****************************************************/
    logic [63:0] mode_line_net;
    logic [63:0] mode_line_reg;
    logic [15:0] mode_hex_char_net;
    logic [15:0] mode_hex_char_reg;
    logic [15:0][4:0] mode_line;
    always_comb begin
        mode_line = '{ bit5'(CHAR_R), bit5'(CHAR_M), bit5'(CHAR_COLON), {1'b1, 3'd0, rm_ctrl[6]}, 
                                        {1'b1, 3'd0, rm_ctrl[5]}, {1'b1, 3'd0, rm_ctrl[4]}, bit5'(CHAR_BLANK), bit5'(CHAR_BLANK),
                                        bit5'(HEX_C), bit5'(CHAR_T), bit5'(CHAR_R), bit5'(CHAR_L), 
                                        bit5'(CHAR_COLON), {1'b1, 3'd0, rm_ctrl[2]}, {1'b1, 3'd0, rm_ctrl[1]}, {1'b1, 3'd0, rm_ctrl[0]}}; 
        CharStr2BitStr(mode_line, mode_line_net, mode_hex_char_net);
    end

    always_ff @( posedge nclk or posedge rst ) begin
        if (rst) begin
            mode_line_reg <= 0;
            mode_hex_char_reg <= 0;
        end
        else begin
            mode_line_reg <= mode_line_net;
            mode_hex_char_reg <= mode_hex_char_net;
        end
    end
    /****************************************************/
    /*      END OF RM_CTRL / MODE LINE FORMATTING     */
    /****************************************************/

    // CHOOSES WHICH DATA TO DISPLAY
    always_ff @(posedge nclk or posedge rst) begin
        if (rst) begin
            line1       <= 0;
            hex_char1   <= {16{1'b1}};
            line2       <= 0;
            hex_char2   <= {16{1'b1}};
        end
        else begin
            if (deb_but[BTN_C]) begin
                line1       <= result;
                hex_char1   <= {16{1'b1}};
                line2       <= flag_line_reg;
                hex_char2   <= flag_hex_char_reg;
            end
            else if (deb_but[BTN_W]) begin
                line1       <= op_a;
                hex_char1   <= {16{1'b1}};
                line2       <= op_b;
                hex_char2   <= {16{1'b1}};
            end
            else if (deb_but[BTN_E]) begin
                line1       <= op_a;
                hex_char1   <= {16{1'b1}};
                line2       <= op_b;
                hex_char2   <= {16{1'b1}};
            end
            else if (deb_but[BTN_N]) begin
                line1       <= 0;
                hex_char1   <= {16{1'b1}};
                line2       <= mode_line_reg;
                hex_char2   <= mode_hex_char_reg;
            end
            else if (deb_but[BTN_S]) begin
                case (display_count)
                    1: begin
                        line1       <= 0;
                        hex_char1   <= {16{1'b1}};
                        line2       <= mode_line_reg;
                        hex_char2   <= mode_hex_char_reg;
                    end
                    2: begin
                        line1       <= result;
                        hex_char1   <= {16{1'b1}};
                        line2       <= flag_line_reg;
                        hex_char2   <= flag_hex_char_reg;
                    end
                    default : begin
                        line1       <= op_a;
                        hex_char1   <= {16{1'b1}};
                        line2       <= op_b;
                        hex_char2   <= {16{1'b1}};
                    end 
                endcase
            end
        end
    end

    logic         refresh_disp;
    always_comb begin
        refresh_disp = |deb_but[4:0];
    end
    lcd_driver driver (.clk(nclk), .refresh_disp(refresh_disp), .*);

    always_comb  begin
        led = deb_but;
    end

    task automatic CharStr2BitStr(input logic [15:0][4:0] char_str, output logic [63:0] bit_str, output logic [15:0] hex_char);

        for (int i = 0; i < 16; i++) begin
            bit_str[4*(i+1)-1 -: 4] = char_str[i][3:0];
            hex_char[i] = char_str[i][4];
        end

    endtask

endmodule
