module alu_fpga #(
    parameter TESTNUM_EXP = 10
) (
    input   logic   clk,
    input   logic   rst_sw,
    output  logic   notest_led,
    output  logic   runningtest_led,
    output  logic   donetest_led,
    output  logic   error_led
);
    
    logic [ TESTNUM_EXP-1 : 0 ] addr;
    logic [             4 : 0 ] ctrl; 
    logic [             1 : 0 ] opgroup; 
    logic [             2 : 0 ] rm;
    logic [             2 : 0 ] drm; 
    logic [            63 : 0 ] opa; 
    logic [            63 : 0 ] opb; 
    logic [            63 : 0 ] opc; 
    logic [            63 : 0 ] exp_out;
    logic [             4 : 0 ] exp_flags;
    logic                       valid_input;

    logic                       done_check;
    logic                       ack;

    logic                       valid_output;
    logic [            63 : 0 ] alu_out; 
    logic [             4 : 0 ] alu_flags;

    logic                       notest;
    logic                       runningtest;
    logic                       donetest;

    always_comb begin : LEDS
        notest_led      =  rst_sw;
        runningtest_led = ~(rst_sw & ~donetest);
        donetest_led    = ~donetest;
    end

    alu_mem mem (
        .clk            (clk),
        .rst_n          (rst_sw),
        .done_check_i   (done_check),
        .done_test_i    (donetest),
        .ack_i          (ack),
        .alu_valid_out_i(valid_output),
        .addr_i         (addr),
        .ctrl_o         (ctrl),
        .opgroup_o      (opgroup),
        .rm_o           (rm),
        .drm_o          (drm),
        .opa_o          (opa),
        .opb_o          (opb),
        .opc_o          (opc),
        .exp_out_o      (exp_out),
        .exp_flags_o    (exp_flags),
        .valid_input_o  (valid_input)
    );

    alu_ctrl control (
        .clk            (clk),
        .rst_n          (rst_sw),
        .done_check_i   (done_check),
        .ack_o          (ack),
        .addr_o         (addr),
        .notest_o       (notest),
        .runningtest_o  (runningtest),    
        .donetest_o     (donetest)
    );

    alu_top dut (
        .clk            (clk),
        .rst_n          (rst_sw),
        .fpdisable_i    (0),
        .valid_i        (valid_input),
        .ack_i          (ack),
        .opa_i          (opa),
        .opb_i          (opb),
        .opc_i          (opc),
        .opgroup_i      (opgroup),
        .ctrl_i         (ctrl),
        .rm_i           (rm),
        .drm_i          (drm),
        .out_o          (alu_out),
        .flags_o        (alu_flags),
        .valid_o        (valid_output)
    );

    alu_check score (
        .clk            (clk),
        .rst_n          (rst_sw),
        .donetest_i     (donetest),
        .ack_i          (ack),
        .addr_i         (addr),
        .ctrl_i         (ctrl),
        .opgroup_i      (opgroup),
        .alu_valid_in_i (valid_input),
        .alu_valid_out_i(valid_output),
        .alu_out_i      (alu_out),
        .alu_flags_i    (alu_flags),
        .exp_out_i      (exp_out),
        .exp_flags_i    (exp_flags),
        .done_check_o   (done_check),
        .error_led      (error_led)
    );


endmodule