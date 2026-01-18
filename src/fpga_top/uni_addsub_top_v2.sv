/*

    Buttons are active LOW with debounce already
 
    Btn3 - OpA      (LeftMost Button)
    Btn2 - OpB
    Btn1 - RM_CTRL, Change LCD Display
    Btn0 - RESET    (RightMost Button)

    Btn3 and Btn2
        - Switch [15: 0] - input data
        - Switch [17:16] - position on the 64 bit input

    Btn1
        - Switch [17:16]
            - 00  - Set the RM_CTRL
            - 10  - Change LCD Display to OpA, OpB, RM_CTRL
            - 11  - Change LCD Display to Result, Flags

    OPA Display:
        Line 1 - "  I OPERAND A  " or S or D
        Line 2 - "xxxxxxxxxxxxxxx"
    OPB Display:
        Line 1 - "  I OPERAND B  " or S or D
        Line 2 - "xxxxxxxxxxxxxxx"
    RM_CTRL Display:
        Line 1 - "   MODE:  ADD   " or SUB
        Line 2 - "    RM:   RNE   " or N/A 
    Flags Display:
        Line 1 - "      FLAGS     "
        Line 2 - "OF:1  UF:1  IN:1"
*/

import fpga_typedef_pkg::*;
import typedefs::*;
module uni_addsub_top_v2 (
    input   logic           clk,
    input   logic           rst_n,
    input   logic [17:0]    sw,
    input   logic [ 3:1]    btn_n,
    output  logic           lcd_on,
    output  logic           lcd_en,
    output  logic           lcd_rw,
    output  logic           lcd_rs,
    inout   wire  [ 7:0]    lcd_data
);
    logic [1:0] cnfg;
    always_comb begin
        cnfg = sw[17:16];
    end

    /********************************  START OF INPUT STORAGE LOGIC   ********************************/

    logic [63:0] opa_reg;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            opa_reg <= 0;
        end
        else if (!btn_n[3]) begin
            opa_reg[16*(cnfg+1) - 1 -: 16] <= sw[15:0];
        end
    end

    logic [63:0] opb_reg;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            opb_reg <= 0;
        end
        else if (!btn_n[2]) begin
            opb_reg[16*(cnfg+1) - 1 -: 16] <= sw[15:0];
        end
    end

    logic [ 7:0] rm_ctrl_reg;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            rm_ctrl_reg <= 0;
        end
        else if (!btn_n[1] && (cnfg == 2'b00)) begin
            rm_ctrl_reg <= sw[7:0];
        end
    end

    /********************************    END OF INPUT STORAGE LOGIC   ********************************/



    /*************************  START OF OUTPUT COMPUTATION AND STORAGE LOGIC   **********************/
	logic [ 2:0] flags_net;
    logic [63:0] result_net;
    uni_addsub DUT (.op_a(opa_reg),
                    .op_b(opb_reg),
                    .rm(rm_t'(rm_ctrl_reg[6:4])),
                    .ctrl(rm_ctrl_reg[2:0]),
                    .out(result_net),
                    .of(flags_net[2]),
                    .uf(flags_net[1]),
                    .nx(flags_net[0]));

    logic [ 2:0] flags_reg;
    logic [63:0] result_reg;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            result_reg <= 0;
            flags_reg  <= 0;
        end
        else begin
            result_reg <= result_net;
            flags_reg  <= flags_net;
        end
    end

    /*************************   END OF OUTPUT COMPUTATION AND STORAGE LOGIC    **********************/



    /********************************    DISPLAY FORMATTING LOGIC    ********************************/

    localparam STR_LEN = 33;

    // OPA
    logic [(STR_LEN*8)-1:0] opa_disp;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            opa_disp <= "   OPERAND  A  \nxxxxxxxxxxxxxxxx&";
        end
        else begin
            if (rm_ctrl_reg[2:1] == 2'b00) begin
                opa_disp[(STR_LEN*8)-1 -: (16*8)]   <= "  I OPERAND A \n";
                opa_disp[(17*8)-1:0]                <= bits2str(1'b1, opa_reg);
            end
            else if (rm_ctrl_reg[2:1] == 2'b10) begin
                opa_disp[(STR_LEN*8)-1 -: (16*8)]   <= "  S OPERAND A \n";
                opa_disp[(17*8)-1:0]                <= bits2str(1'b1, {32'd0, opa_reg[63], opa_reg[52 +: 8], opa_reg[51 -: 23]});
            end
            else if (rm_ctrl_reg[2:1] == 2'b11) begin
                opa_disp[(STR_LEN*8)-1 -: (16*8)]   <= "  D OPERAND A \n";
                opa_disp[(17*8)-1:0]                <= bits2str(1'b0, opa_reg);
            end
        end
    end

    // OPB
    logic [(STR_LEN*8)-1:0] opb_disp;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            opb_disp <= "   OPERAND  B  \nxxxxxxxxxxxxxxxx\n";
        end
        else begin
            if (rm_ctrl_reg[2:1] == 2'b00) begin
                opb_disp[(STR_LEN*8)-1 -: (16*8)]   <= "  I OPERAND B \n";
                opb_disp[(17*8)-1:0]                <= bits2str(1'b1, opb_reg);
            end
            else if (rm_ctrl_reg[2:1] == 2'b10) begin
                opb_disp[(STR_LEN*8)-1 -: (16*8)]   <= "  S OPERAND B \n";
                opb_disp[(17*8)-1:0]                <= bits2str(1'b1, {32'd0, opb_reg[63], opb_reg[52 +: 8], opb_reg[51 -: 23]});
            end
            else if (rm_ctrl_reg[2:1] == 2'b11) begin
                opb_disp[(STR_LEN*8)-1 -: (16*8)]   <= "  D OPERAND B \n";
                opb_disp[(17*8)-1:0]                <= bits2str(1'b0, opb_reg);
            end
        end
    end

    // RM_CTRL
    logic [(STR_LEN*8)-1:0] rm_ctrl_disp;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            rm_ctrl_disp <= "   MODE:  NOP  \n    RM:   N/A   &";
        end
        else begin
            // MODE
            if (rm_ctrl_reg[0] == 1'b0) begin
                rm_ctrl_disp[(STR_LEN*8)-1 -: (16*8)] <= "   MODE:  ADD  \n";
            end
            else begin
                rm_ctrl_disp[(STR_LEN*8)-1 -: (16*8)] <= "   MODE:  SUB  \n";
            end
            // RM
            case (rm_t'(rm_ctrl_reg[6:4]))
                RNE: rm_ctrl_disp[(17*8)-1:0]       <= "    RM:   RNE   &";
                RTZ: rm_ctrl_disp[(17*8)-1:0]       <= "    RM:   RTZ   &";
                RDN: rm_ctrl_disp[(17*8)-1:0]       <= "    RM:   RDN   &";
                RUP: rm_ctrl_disp[(17*8)-1:0]       <= "    RM:   RUP   &";
                RMM: rm_ctrl_disp[(17*8)-1:0]       <= "    RM:   RMM   &";
                default: rm_ctrl_disp[(17*8)-1:0]   <= "    RM:   N/A   &";
            endcase
        end
    end

    // RESULT
    logic [(STR_LEN*8)-1:0] result_disp;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            result_disp <= "     RESULT    \nxxxxxxxxxxxxxxxx&";
        end
        else if ( !btn_n[1] ) begin
            if (rm_ctrl_reg[2:1] == 2'b00) begin
                result_disp[(STR_LEN*8)-1 -: (16*8)]   <= "    I RESULT   \n";
                result_disp[(17*8)-1:0]                <= bits2str(1'b1, result_reg);
            end
            else if (rm_ctrl_reg[2:1] == 2'b10) begin
                result_disp[(STR_LEN*8)-1 -: (16*8)]   <= "    S RESULT   \n";
                result_disp[(17*8)-1:0]                <= bits2str(1'b1, {32'd0, result_reg[63], result_reg[52 +: 8], result_reg[51 -: 23]});
            end
            else if (rm_ctrl_reg[2:1] == 2'b11) begin
                result_disp[(STR_LEN*8)-1 -: (16*8)]   <= "    D RESULT   \n";
                result_disp[(17*8)-1:0]                <= bits2str(1'b0, result_reg);
            end
        end
    end

    // FLAGS
    logic [(STR_LEN*8)-1:0] flags_disp;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            flags_disp <= "      FLAGS    \nOF:x  UF:x  IN:x&";
        end
        else if (!btn_n[1] && !rm_ctrl_reg[2] ) begin
            flags_disp <= "      FLAGS    \nOF:x  UF:x  IN:x&";
        end
        else if ( !btn_n[1] &&  rm_ctrl_reg[2] )begin
            flags_disp[(STR_LEN*8)-1 -: (16*8)] <= "      FLAGS     \n";
            flags_disp[(17*8)-1 -: 3*8]         <= "OF:";
            flags_disp[(14*8)-1 -:   8]         <= (flags_reg[2]) ? "1" : "0";
            flags_disp[(13*8)-1 -: 5*8]         <= "  UF:";
            flags_disp[(8*8)-1 -:    8]         <= (flags_reg[1]) ? "1" : "0";
            flags_disp[(7*8)-1 -:  5*8]         <= "  IN:";
            flags_disp[(2*8)-1 -:    8]         <= (flags_reg[0]) ? "1" : "0";
            flags_disp[(1*8)-1 -:    8]         <= "&";
        end
    end

    /********************************  END OF DISPLAY FORMATTING LOGIC    ********************************/



    /********************************    FINAL DISPLAY STATE LOGIC    ********************************/
    typedef enum logic [2:0] { 
        OPA, OPB, RM_CTRL, RESULT, FLAGS
    } display_state_t;

    display_state_t display_state;
    display_state_t next_display_state;
    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            display_state <= OPA;
        end
        else begin
            display_state <= next_display_state;
        end
    end

    always_comb begin
        if (!btn_n[3]) begin
            next_display_state = OPA;
        end
        else if (!btn_n[2]) begin
            next_display_state = OPB;
        end
        else if (cnfg == 2'b00 && !btn_n[1]) begin
            next_display_state = RM_CTRL;
        end
        else if (cnfg == 2'b01 && !btn_n[1]) begin
            next_display_state = (display_state == OPA) ? OPB : OPA;
        end
        else if (cnfg == 2'b10 && !btn_n[1]) begin
            next_display_state = RESULT;
        end
        else if (cnfg == 2'b11 && !btn_n[1]) begin
            next_display_state = FLAGS;
        end
        else begin
            next_display_state = display_state;
        end
    end

    logic [(STR_LEN*8)-1:0] str;
    always_comb begin
            case (display_state)
                OPA: begin
                    str = opa_disp;
                end 
                OPB: begin
                    str = opb_disp;
                end
                RM_CTRL: begin
                    str = rm_ctrl_disp;
                end
                RESULT: begin
                    str = result_disp;
                end  
                FLAGS: begin
                    str = flags_disp;
                end
                default: begin
                    str = "               \n                &";
                end
            endcase
    end

    always_comb begin
        lcd_on = 1'b1;
    end

    lcd_driver driver ( .clk      (clk),
                        .rst_n    (rst_n),
                        .print_str(~&btn_n[3:1]),
                        .str      (str),
                        .lcd_rw   (lcd_rw),
                        .lcd_rs   (lcd_rs),
                        .lcd_en   (lcd_en),
                        .lcd_data (lcd_data)
                       );

    function automatic logic [(17*8)-1:0] bits2str (input logic is32Bit, input logic [63:0] bit_i);
        logic [(16*8)-1:0] str_o;
        for(int i = 0; i < 16; i++) begin
            if ( is32Bit && ( i < 4 || i > 11 ) ) begin
                str_o[8*(16-i) - 1 -: 8] = " ";
            end
            else begin
                if (is32Bit) begin
                    str_o[8*(16-i) - 1 -: 8] = hex2char(bit_i[4*(12-i) - 1 -: 4]);
                end
                else begin
                    str_o[8*(16-i) - 1 -: 8] = hex2char(bit_i[4*(16-i) - 1 -: 4]);
                end
            end
        end
        return {str_o, "&"};
    endfunction

    function automatic logic [7:0] hex2char (input logic [3:0] in);
        case (in)
            0: return "0";
            1: return "1";
            2: return "2";
            3: return "3";
            4: return "4";
            5: return "5";
            6: return "6";
            7: return "7";
            8: return "8";
            9: return "9";
            10: return "A";
            11: return "B";
            12: return "C";
            13: return "D";
            14: return "E";
            15: return "F";
        endcase
    endfunction
endmodule