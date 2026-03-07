`ifdef VERILATOR
    `include "src/alu_operators/output_store.sv"
`endif

`timescale 1ns/100ps

module output_store_test;
    
    bit        clk;
    bit        rst_n;
    bit        valid_i;
    bit        ack_i;
    bit [63:0] result_i;
    bit [ 4:0] flags_i;
    bit [63:0] result_o;
    bit [ 4:0] flags_o;
    bit        valid_o;
    bit        ready_o;

    output_store dut (.*);

    initial begin
        clk = 0;
        forever #1 clk = ~clk;
    end

    initial begin
        $dumpfile("output_store.vcd");
        $dumpvars(0, dut);
    end

    initial begin
        rst_n       = 0;
        valid_i     = 0;
        ack_i       = 0;
        result_i    = 0;
        flags_i     = 0;

        @(posedge clk);

        rst_n       = 1;

        @(posedge clk);
        valid_i     = 1;
        random();
        
        repeat (5) begin
            @(posedge clk);
            random();
        end
        
        @(posedge clk);
        ack_i = 1;
        
        repeat (50) begin
            random();
            @(posedge clk);
            if (1'($urandom)) ack_i     = 0;
            if (1'($urandom)) @(posedge clk);
            if (1'($urandom)) valid_i   = 0;
            @(posedge clk);
            if (1'($urandom)) ack_i     = 1;
            if (1'($urandom)) valid_i   = 1;
        end

        $finish();

    end

    task automatic random;
        output_store_test.result_i    = $random;
        output_store_test.flags_i     = $random;
    endtask //automatic

endmodule