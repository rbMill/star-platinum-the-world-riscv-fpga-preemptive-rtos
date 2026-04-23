module alu_ctrl #(
    parameter TESTNUM_EXP = 10
)(
    input   logic                       clk,
    input   logic                       rst_n,
    input   logic                       done_check_i,
    output  logic                       ack_o,
    output  logic [ TESTNUM_EXP-1 : 0 ] addr_o,
    output  logic                       notest_o,
    output  logic                       runningtest_o,
    output  logic                       donetest_o
);
    
    integer addr_counter;

    always_ff @( posedge clk ) begin : ADDRESS_COUNTER
        if (!rst_n) begin
            addr_counter <= 0;
        end
        else if (ack_o) begin
            addr_counter <= addr_counter + 1;
        end
        // else if (done_check_i) begin
        //     addr_counter <= addr_counter + 1;
        // end
    end

    assign addr_o = addr_counter;

    always_ff @( posedge clk ) begin : ACKNOWLEDGE
        if (!rst_n || ack_o) begin
            ack_o <= 0;
        end
        else if (done_check_i) begin
            ack_o <= 1;
        end
    end

    always_ff @( posedge clk ) begin : NO_TEST_LED
        notest_o <= !rst_n;
    end

    always_ff @( posedge clk ) begin : TEST_RUNNING
        runningtest_o <= rst_n;
    end

    always_ff @( posedge clk ) begin : TEST_DONE
        if (!rst_n) begin
            donetest_o <= 0;
        end
        else if ( (addr_counter >= (2**TESTNUM_EXP - 1)) & done_check_i ) begin
            donetest_o <= 1;
        end
    end

endmodule