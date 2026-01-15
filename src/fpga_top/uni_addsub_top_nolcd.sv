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
    output  logic [7:0]   led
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

    typedef enum logic [3:0] { 
        HEX_1_0,
        HEX_3_2,
        HEX_5_4,
        HEX_7_6,
        HEX_9_8,
        HEX_11_10,
        HEX_13_12,
        HEX_15_14
     } hex_state_t;

    typedef enum logic [2:0] { 
        OPA,
        OPB,
        RM_CTRL,
        RESULT,
        FLAGS
     } display_state_t;

    // WHICH TO DISPLAY
    display_state_t display_state;
    display_state_t next_display_state;
    always_ff @( posedge nclk or posedge rst ) begin
        if (rst) begin
            display_state <= 0;
        end
        else if (deb_but[BTN_S]) begin
            display_state <= next_display_state;
        end
    end

    always_comb begin
        if (deb_but[BTN_S]) begin
            next_display_state = display_state_t'((int'(display_state) + 1) % 5);
        end
        else begin
            next_display_state = display_state;
        end
    end

    // OPA
    logic [DWIDTH-1:0] op_a;
    hex_state_t opa_state;
    hex_state_t next_opa_state;
    always_ff @( posedge nclk or posedge rst) begin : OPA_BUF
        if (rst) begin
            op_a        <= 0;
            opa_state   <= HEX_1_0;
        end
        else if (deb_but[BTN_W]) begin
            op_a        <= {(op_a[0 +: 56]), sw};
            opa_state   <= next_opa_state;
        end
    end

    always_comb begin
        if (deb_but[BTN_C] && display_state == OPA) begin
            next_opa_state = hex_state_t'(int'(opa_state) + 1);
        end
        else begin
            next_opa_state = opa_state;
        end
    end

    // OPB
    logic [DWIDTH-1:0] op_b;
    hex_state_t opb_state;
    hex_state_t next_opb_state;
    always_ff @( posedge nclk or posedge rst) begin : OPB_BUF
        if (rst) begin
            op_b        <= 0;
            opb_state   <= HEX_1_0;
        end
        else if (deb_but[BTN_W]) begin
            op_b        <= {(op_b[0 +: 56]), sw};
            opb_state   <= next_opb_state;
        end
    end

    always_comb begin
        if (deb_but[BTN_C] && display_state == OPB) begin
            next_opb_state = hex_state_t'(int'(opb_state) + 1);
        end
        else begin
            next_opb_state = opb_state;
        end
    end
    
    // RM_CTRL
    logic [7:0] rm_ctrl;
    always_ff @( posedge nclk or posedge rst ) begin : RM_CTRL_BUF
        if (rst) begin
            rm_ctrl <= 0;
        end
        else if (deb_but[BTN_N]) begin
            rm_ctrl <= sw;
        end
    end

    // RESULT AND FLAGS
    logic [DWIDTH-1:0] reg_result;
    logic [       2:0] reg_flags;
    logic [DWIDTH-1:0] result;
    logic [       2:0] flags;
    always_ff @( posedge nclk or posedge rst ) begin
        if (rst) begin
            reg_result  <= 0;
            reg_flags   <= 0;
        end
        else begin
            reg_result  <= result;
            reg_flags   <= flags;
        end
    end

    // RESULT STATE
    hex_state_t res_state;
    hex_state_t next_res_state;
    always_ff @( posedge nclk or posedge rst) begin : OPB_BUF
        if (rst) begin
            res_state   <= HEX_1_0;
        end
        else begin
            res_state   <= next_res_state;
        end
    end

    always_comb begin
        if (deb_but[BTN_C] && display_state == RESULT) begin
            next_res_state = hex_state_t'(int'(res_state) + 1);
        end
        else begin
            next_res_state = res_state;
        end
    end

    uni_addsub DUT (.op_a(op_a),
                    .op_b(op_b),
                    .rm(rm_ctrl[6:4]),
                    .ctrl(rm_ctrl[2:0]),
                    .out(result),
                    .uf(flags[2]),
                    .of(flags[1]),
                    .nx(flags[0]));


    // LED OUTPUT
    always_comb begin
        if ( display_state == OPA ) begin
            led = op_a[8*(int'(opa_state) + 1) - 1 -: 8];
        end
        else if ( display_state == OPB ) begin
            led = op_b[8*(int'(opb_state) + 1) - 1 -: 8];
        end
        else if (display_state == RM_CTRL) begin
            led = rm_ctrl;
        end
        else if ( display_state == RESULT ) begin
            led =  reg_result[8*(int'(led_state-17) + 1) - 1 -: 8];
        end
        else if (display_state == FLAGS) begin
            led = {5'd0, reg_flags};
        end
        else begin
            led = 0;
        end
    end

endmodule
