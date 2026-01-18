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
module uni_addsub_quartus (
    input   logic           clk,
    input   logic           rst_n,
    input   logic [17:0]    sw,
    input   logic [ 3:1]    btn_n,
    output  logic           lcd_on,
    output  logic           lcd_en,
    output  logic           lcd_rw,
    output  logic           lcd_rs,
    inout   wire  [ 3:0]    lcd_data
);

    logic nclk;  
    clockdiv #(.DIV(200)) div (
        .clk    (clk),
        .rst_n  (rst_n),
        .nclk   (nclk)
    );

    logic [1:0] cnfg;
    always_comb begin
        cnfg = sw[17:16];
    end


    /********************************  START OF INPUT STORAGE LOGIC   ********************************/

    logic [63:0] opa_reg;
    always_ff @( posedge nclk or negedge rst_n ) begin
        if (!rst_n) begin
            opa_reg <= 0;
        end
        else if (!btn_n[3]) begin
            opa_reg[16*(cnfg+1) - 1 -: 16] <= sw[15:0];
        end
    end

    logic [63:0] opb_reg;
    always_ff @( posedge nclk or negedge rst_n ) begin
        if (!rst_n) begin
            opb_reg <= 0;
        end
        else if (!btn_n[2]) begin
            opb_reg[16*(cnfg+1) - 1 -: 16] <= sw[15:0];
        end
    end

    logic [ 7:0] rm_ctrl_reg;
    always_ff @( posedge nclk or negedge rst_n ) begin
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
    always_ff @( posedge nclk or negedge rst_n ) begin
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



    /********************************    INPUT DISPLAY STATE LOGIC    ********************************/
    typedef enum logic [1:0] { 
        OPA, OPB, RM_CTRL
     } input_display_t;    

    input_display_t input_display;
    input_display_t next_input_display;
    always_ff @( posedge nclk or negedge rst_n ) begin
        if (!rst_n) begin
            input_display <= OPA;
        end
        else begin
            input_display <= next_input_display;
        end
    end

    always_comb begin
        if (cnfg == 2'b10 && !btn_n[1]) begin
            next_input_display = input_display_t'((int'(input_display) + 1) % 3);
        end
        else if (!btn_n[3]) begin
            next_input_display = OPA;
        end
        else if (!btn_n[2]) begin
            next_input_display = OPB;
        end
        else if (cnfg == 2'b00 && !btn_n[1]) begin
            next_input_display = RM_CTRL;
        end
        else begin
            next_input_display = input_display;
        end
    end

    /******************************** END OF INPUT DISPLAY STATE LOGIC ********************************/



    /********************************    OUTPUT DISPLAY STATE LOGIC    ********************************/
    typedef enum logic { 
        RESULT, FLAGS
    } output_display_t;

    output_display_t output_display;
    output_display_t next_output_display;
    always_ff @( posedge nclk or negedge rst_n ) begin : blockName
        if (!rst_n) begin
            output_display <= RESULT;
        end
        else begin
            output_display <= next_output_display;
        end
    end

    always_comb begin
        if (cnfg == 2'b11 && !btn_n[1]) begin
            next_output_display = output_display_t'(int'(output_display) + 1);
        end
        else begin
            next_output_display = output_display;
        end
    end

    /******************************** END OF OUTPUT DISPLAY STATE LOGIC ********************************/



    /********************************    DISPLAY FORMATTING LOGIC    ********************************/

    // OPA
    logic [63:0] opa_line1_reg;
    logic [15:0] opa_hex_char1_reg;
    logic [63:0] opa_line1_net;
    logic [15:0] opa_hex_char1_net;
    char_t opa_char_str1 [15:0];

    always_ff @( posedge nclk or negedge rst_n ) begin
        if (!rst_n) begin
            opa_line1_reg <= 0;
            opa_hex_char1_reg <= {16{1'b1}};
            opa_char_str1 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_O, CH_P, CH_E, CH_R, 
                            CH_A, CH_N, CH_D, CH_BLANK, CH_A, CH_BLANK, CH_BLANK, CH_BLANK};        
        end
        else begin
            opa_line1_reg       <= opa_line1_net;
            opa_hex_char1_reg   <= opa_hex_char1_net;

            case (rm_ctrl_reg[2:1])
                2'b00: opa_char_str1 <= '{CH_BLANK, CH_BLANK, CH_I, CH_BLANK, CH_O, CH_P, CH_E, CH_R, 
                                        CH_A, CH_N, CH_D, CH_BLANK, CH_A, CH_BLANK, CH_BLANK, CH_BLANK};
                2'b10: opa_char_str1 <= '{CH_BLANK, CH_BLANK, CH_S, CH_BLANK, CH_O, CH_P, CH_E, CH_R, 
                                        CH_A, CH_N, CH_D, CH_BLANK, CH_A, CH_BLANK, CH_BLANK, CH_BLANK};
                2'b11: opa_char_str1 <= '{CH_BLANK, CH_BLANK, CH_D, CH_BLANK, CH_O, CH_P, CH_E, CH_R, 
                                        CH_A, CH_N, CH_D, CH_BLANK, CH_A, CH_BLANK, CH_BLANK, CH_BLANK};
                default: opa_char_str1 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, 
                                        CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK};
            endcase

        end
    end

    always_comb begin
        CharStr2BitStr(opa_char_str1, opa_line1_net, opa_hex_char1_net);
    end

    // OPB
    logic [63:0] opb_line1_reg;
    logic [15:0] opb_hex_char1_reg;
    logic [63:0] opb_line1_net;
    logic [15:0] opb_hex_char1_net;
    char_t opb_char_str1  [15:0];
    always_ff @( posedge nclk or negedge rst_n ) begin
        if (!rst_n) begin
            opb_line1_reg <= 0;
            opb_hex_char1_reg <= {16{1'b1}};
            opb_char_str1 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_O, CH_P, CH_E, CH_R, 
                            CH_A, CH_N, CH_D, CH_BLANK, CH_B, CH_BLANK, CH_BLANK, CH_BLANK};
        end
        else begin
            opb_line1_reg       <= opb_line1_net;
            opb_hex_char1_reg   <= opb_hex_char1_net;

            case (rm_ctrl_reg[2:1])
                2'b00: opb_char_str1    <= '{CH_BLANK, CH_BLANK, CH_I, CH_BLANK, CH_O, CH_P, CH_E, CH_R, 
                                            CH_A, CH_N, CH_D, CH_BLANK, CH_B, CH_BLANK, CH_BLANK, CH_BLANK};
                2'b10: opb_char_str1    <= '{CH_BLANK, CH_BLANK, CH_S, CH_BLANK, CH_O, CH_P, CH_E, CH_R, 
                                            CH_A, CH_N, CH_D, CH_BLANK, CH_B, CH_BLANK, CH_BLANK, CH_BLANK};
                2'b11: opb_char_str1    <= '{CH_BLANK, CH_BLANK, CH_D, CH_BLANK, CH_O, CH_P, CH_E, CH_R, 
                                            CH_A, CH_N, CH_D, CH_BLANK, CH_B, CH_BLANK, CH_BLANK, CH_BLANK};
                default: opb_char_str1  <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_O, CH_P, CH_E, CH_R, 
                                            CH_A, CH_N, CH_D, CH_BLANK, CH_B, CH_BLANK, CH_BLANK, CH_BLANK};
            endcase
        end
    end

    always_comb begin
        CharStr2BitStr(opb_char_str1, opb_line1_net, opb_hex_char1_net);
    end

    // CTRL
    logic [63:0] ctrl_line1_reg;
    logic [15:0] ctrl_hex_char1_reg;
    logic [63:0] ctrl_line1_net;
    logic [15:0] ctrl_hex_char1_net;
    char_t ctrl_char_str1 [15:0];
    always_ff @( posedge nclk or negedge rst_n ) begin
        if (!rst_n) begin
            ctrl_line1_reg <= 0;
            ctrl_hex_char1_reg <= {16{1'b1}};
            ctrl_char_str1 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_M, CH_O, CH_D, CH_E, 
                                CH_COLON, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK};
        end
        else begin
            ctrl_line1_reg      <= ctrl_line1_net;
            ctrl_hex_char1_reg  <= ctrl_hex_char1_net;

            case (rm_ctrl_reg[0])
                1'b0: ctrl_char_str1 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_M, CH_O, CH_D, CH_E, 
                                         CH_COLON, CH_BLANK, CH_A, CH_D, CH_D, CH_BLANK, CH_BLANK, CH_BLANK};        
                1'b1: ctrl_char_str1 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_M, CH_O, CH_D, CH_E, 
                                         CH_COLON, CH_BLANK, CH_S, CH_U, CH_B, CH_BLANK, CH_BLANK, CH_BLANK};
            endcase
        end
    end

    always_comb begin
        CharStr2BitStr(ctrl_char_str1, ctrl_line1_net, ctrl_hex_char1_net); 
    end

    // RM
    logic [63:0] rm_line2_reg;
    logic [15:0] rm_hex_char2_reg;
    logic [63:0] rm_line2_net;
    logic [15:0] rm_hex_char2_net;
    char_t rm_char_str2 [15:0];
    always_ff @( posedge nclk or negedge rst_n ) begin
        if (!rst_n) begin
            rm_line2_reg <= 0;
            rm_hex_char2_reg <= {16{1'b1}};
            rm_char_str2 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_R, CH_M, CH_COLON, CH_BLANK,
                            CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK};
        end
        else if (rm_ctrl_reg[2]) begin
            rm_line2_reg        <= rm_line2_net;
            rm_hex_char2_reg    <= rm_hex_char2_net;
            case (rm_ctrl_reg[6:4])
                3'b000: rm_char_str2 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_R, CH_M, CH_COLON, CH_BLANK,
                                         CH_BLANK, CH_BLANK, CH_R, CH_N, CH_E, CH_BLANK, CH_BLANK, CH_BLANK};
                3'b001: rm_char_str2 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_R, CH_M, CH_COLON, CH_BLANK,
                                         CH_BLANK, CH_BLANK, CH_R, CH_T, CH_Z, CH_BLANK, CH_BLANK, CH_BLANK};
                3'b010: rm_char_str2 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_R, CH_M, CH_COLON, CH_BLANK,
                                         CH_BLANK, CH_BLANK, CH_R, CH_D, CH_N, CH_BLANK, CH_BLANK, CH_BLANK};
                3'b011: rm_char_str2 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_R, CH_M, CH_COLON, CH_BLANK,
                                         CH_BLANK, CH_BLANK, CH_R, CH_U, CH_P, CH_BLANK, CH_BLANK, CH_BLANK};
                3'b100: rm_char_str2 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_R, CH_M, CH_COLON, CH_BLANK,
                                         CH_BLANK, CH_BLANK, CH_R, CH_M, CH_M, CH_BLANK, CH_BLANK, CH_BLANK};
                default: rm_char_str2 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_R, CH_M, CH_COLON, CH_BLANK,
                                         CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK};
            endcase
        end
        else begin
            rm_line2_reg        <= rm_line2_net;
            rm_hex_char2_reg    <= rm_hex_char2_net;
            rm_char_str2 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_R, CH_M, CH_COLON, CH_BLANK,
                            CH_BLANK, CH_BLANK, CH_N, CH_SLASH, CH_A, CH_BLANK, CH_BLANK, CH_BLANK};
        end
    end
    always_comb begin
        CharStr2BitStr(rm_char_str2, rm_line2_net, rm_hex_char2_net);
    end

    // RESULT
    logic [63:0] result_line1_reg;
    logic [15:0] result_hex_char1_reg;
    logic [63:0] result_line1_net;
    logic [15:0] result_hex_char1_net;
    char_t result_char_str1  [15:0];
    always_ff @( posedge nclk or negedge rst_n ) begin
        if (!rst_n) begin
            result_line1_reg <= 0;
            result_hex_char1_reg <= {16{1'b1}};
            result_char_str1 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_R, CH_E, CH_S, CH_U, 
                                CH_L, CH_T, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK};
        end
        else begin
            result_line1_reg <= result_line1_net;
            result_hex_char1_reg <= result_hex_char1_net;
        end
    end
    always_comb begin
        CharStr2BitStr(result_char_str1, result_line1_net, result_hex_char1_net);
    end

    // FLAGS Line 1
    logic [63:0] flags_line1_reg;
    logic [15:0] flags_hex_char1_reg;
    logic [63:0] flags_line1_net;
    logic [15:0] flags_hex_char1_net;
    char_t flags_char_str1 [15:0];
    always_ff @( posedge nclk or negedge rst_n ) begin
        if (!rst_n) begin
            flags_line1_reg <= 0;
            flags_hex_char1_reg <= {16{1'b1}};
            flags_char_str1 <= '{CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_F, CH_L, 
                            CH_A, CH_G, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK, CH_BLANK};
        end
        else begin
            flags_line1_reg <= flags_line1_net;
            flags_hex_char1_reg <= flags_hex_char1_net;
        end
    end
    always_comb begin
        CharStr2BitStr(flags_char_str1, flags_line1_net, flags_hex_char1_net);
    end

    // FLAGS Line 2
    logic [63:0] flags_line2_reg;
    logic [15:0] flags_hex_char2_reg;
    logic [63:0] flags_line2_net;
    logic [15:0] flags_hex_char2_net;
    char_t flags_char_str2 [15:0];
    always_ff @( posedge nclk or negedge rst_n ) begin
        if (!rst_n) begin
            flags_line2_reg <= 0;
            flags_hex_char2_reg <= {16{1'b1}};
            flags_char_str2 <= '{CH_O, CH_F, CH_COLON, char_t'(flags_reg[2]), CH_BLANK, CH_BLANK, CH_O, CH_F,
                            CH_COLON, char_t'(flags_reg[1]), CH_BLANK, CH_BLANK, CH_I, CH_N, CH_COLON, char_t'(flags_reg[0])};
        end
        else begin
            flags_line2_reg <= flags_line2_net;
            flags_hex_char2_reg <= flags_hex_char2_net;
        end
    end
    always_comb begin
        CharStr2BitStr(flags_char_str2, flags_line2_net, flags_hex_char2_net);
    end

    /********************************  END OF DISPLAY FORMATTING LOGIC    ********************************/



    /********************************    FINAL DISPLAY STATE LOGIC    ********************************/
    typedef enum logic { 
        INPUT, OUTPUT
    } display_state_t;

    display_state_t display_state;
    display_state_t next_display_state;
    always_ff @( posedge nclk or negedge rst_n ) begin
        if (!rst_n) begin
            display_state <= INPUT;
        end
        else begin
            display_state <= next_display_state;
        end
    end

    always_comb begin
        if (~&btn_n[3:2] || (!btn_n[1] && !cnfg[0])) begin
            next_display_state = INPUT;
        end
        else if (!btn_n[1] && cnfg[0]) begin
            next_display_state = OUTPUT;
        end
        else begin
            next_display_state = display_state;
        end    
    end

    logic [63:0]  line1;
    logic [15:0]  hex_char1;
    logic [63:0]  line2;
    logic [15:0]  hex_char2;
    always_comb begin
        if (display_state == INPUT) begin
            case (input_display)
                OPA: begin
                    line1       = opa_line1_reg;
                    hex_char1   = opa_hex_char1_reg;
                    line2       = opa_reg;
                    hex_char2   = {16{1'b1}};
                end 
                OPB: begin
                    line1       = opb_line1_reg;
                    hex_char1   = opb_hex_char1_reg;
                    line2       = opb_reg;
                    hex_char2   = {16{1'b1}};
                end
                RM_CTRL: begin
                    line1       = ctrl_line1_reg;
                    hex_char1   = ctrl_hex_char1_reg;
                    line2       = rm_line2_reg;
                    hex_char2   = rm_hex_char2_reg;
                end
                default: begin
                    line1       = 0;
                    hex_char1   = {16{1'b1}};
                    line2       = 0;
                    hex_char2   = {16{1'b1}};
                end
            endcase
        end
        else begin
            case (output_display)
                RESULT: begin
                    line1       = result_line1_reg;
                    hex_char1   = result_hex_char1_reg;
                    line2       = result_reg;
                    hex_char2   = {16{1'b1}};
                end  
                FLAGS: begin
                    line1       = flags_line1_reg;
                    hex_char1   = flags_hex_char1_reg;
                    line2       = flags_line2_reg;
                    hex_char2   = flags_hex_char2_reg;
                end
            endcase
        end
    end

    always_comb begin
        lcd_on = 1'b1;
    end

    lcd_driver driver (
        .clk        (nclk),
        .rst_n        (rst_n),
        .line1      (line1),
        .hex_char1  (hex_char1),
        .line2      (line2),
        .hex_char2  (hex_char2),
        .refresh_disp(~&btn_n[3:1]),
        .lcd_en     (lcd_en),
        .lcd_rw     (lcd_rw),
        .lcd_rs     (lcd_rs),
        .lcd_data   (lcd_data)
    );

    task automatic CharStr2BitStr(input char_t char_str [15:0], output logic [63:0] bit_str, output logic [15:0] hex_char);

        for (int i = 0; i < 16; i++) begin
            bit_str[4*(i+1)-1 -: 4] = char_str[i][3:0];
            hex_char[i] = char_str[i][4];
        end

    endtask

endmodule