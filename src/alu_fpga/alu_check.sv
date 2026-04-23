module alu_check #(
    parameter TESTNUM_EXP = 10
)(
    input   logic                       clk,
    input   logic                       rst_n,
    input   logic                       donetest_i,
    input   logic                       ack_i,
    input   logic [ TESTNUM_EXP-1 : 0 ] addr_i,
    input   logic [             4 : 0 ] ctrl_i,
    input   logic [             1 : 0 ] opgroup_i,
    input   logic                       alu_valid_in_i,
    input   logic                       alu_valid_out_i,
    input   logic [            63 : 0 ] alu_out_i,
    input   logic [             4 : 0 ] alu_flags_i,
    input   logic [            63 : 0 ] exp_out_i,
    input   logic [             4 : 0 ] exp_flags_i,
    output  logic                       done_check_o,
    output  logic                       error_led
);

    integer                             error_count;
    logic [ (2**TESTNUM_EXP - 1) : 0 ]  error_arr;
    logic                               isIncorrect;
    logic                               fma_fpOps;
    logic                               divsqrt_fpOps;
    logic                               opgroup3_int_output;
    logic [ (2**TESTNUM_EXP - 1) : 0 ]  mask;
    logic [ (2**TESTNUM_EXP - 1) : 0 ]  isIncorrect_mask;

    always_comb begin : MASK
        mask = 1 << addr_i;
    end

    always_comb begin : IS_INCORRECT_MASK
        isIncorrect_mask = isIncorrect << addr_i;
    end

    always_ff @( posedge clk ) begin : ERROR_ARRAY
        if (!rst_n) begin
            error_arr <= 0;
        end
        else if (done_check_o) begin
            error_arr <= error_arr | ( mask & isIncorrect_mask );
        end
    end

    always_ff @( posedge clk ) begin : ERROR_COUNT
        if (!rst_n) begin
            error_count <= 0;
        end
        else if (done_check_o) begin
            error_count <= error_count + isIncorrect;
        end
    end

    always_ff @( posedge clk ) begin : DONE_CHECK
        if (!rst_n | done_check_o) begin
            done_check_o <= 0;
        end
        else if (alu_valid_out_i & !ack_i) begin
            done_check_o <= 1;
        end
    end

    always_comb begin
        fma_fpOps           = (ctrl_i[2] & ~&ctrl_i[4:3]) | (ctrl_i[4:3] == 2'b10);
        divsqrt_fpOps       = ctrl_i[2];
        opgroup3_int_output = ctrl_i == 5'b01011 | ( (&ctrl_i[4:3]) & (~^ctrl_i[1:0]) );
    end

    always_comb begin : IS_INCORRECT
        if ( ( (opgroup_i == 0) &  fma_fpOps )          | 
             ( (opgroup_i == 1) &  divsqrt_fpOps )      |
             ( (opgroup_i == 3) & !opgroup3_int_output ) ) begin
            isIncorrect = ~( (alu_out_i == exp_out_i) & (alu_flags_i == exp_flags_i) ); 
        end
        else begin
            isIncorrect = ~( alu_out_i[31:0] == exp_out_i[31:0] );
        end
    end

    always_comb begin : ERROR_LED
        error_led = donetest_i & ~(|error_arr | |error_count);
    end

endmodule