`timescale 1ns/100ps
import typedefs::*;
import param::*;
module uni_divsqrt_test;
    
    bit        clk;
    bit        rst_n;
    bit        valid_i;
    bit [63:0] opa_i;
    bit [63:0] opb_i;
    bit [ 2:0] ctrl_i;
    rm_t         rm_i;
    bit [63:0] out_o;
    bit [ 4:0] flags_o;
    bit        valid_o;

    uni_divsqrt dut (.*);

    initial begin
        clk = 0;
        forever #1 clk = ~clk;
    end

    initial begin
        $dumpfile("uni_divsqrt.vcd");
        $dumpvars(0, dut);
    end

    
    int file;
    int ref_result;
    int correct;
    int total;
    bit isCorrect;
    initial begin

        `ifdef VERILATOR
            file = $fopen("test/tb_results/uni_divsqrt.txt");
        `else
            file = $fopen("test/tb_results/uni_divsqrt_VSIM.txt");
        `endif

        rst_n   = 0;
        valid_i = 0;
        opa_i   = 0;
        opb_i   = 0;
        ctrl_i  = 0;
        rm_i    = RNE;

        @(posedge clk);
        rst_n   = 1;
        @(posedge clk);

        repeat (TESTNUM) begin
            #0.5;
            valid_i = 1;
            opa_i   = 31'($urandom);
            opb_i   = 31'($urandom);
            // opa_i   = $urandom_range(10);
            // opb_i   = $urandom_range(1, 10);
            ref_result = opa_i[31:0] / opb_i[31:0];
            @(posedge(~clk && valid_o));
            isCorrect  = out_o[31:0] == ref_result;
            assert(isCorrect) begin
                correct++;
            end
            else begin
                $fdisplay(file, " OpA: %d %b", $signed(opa_i), opa_i);
                $fdisplay(file, " OpB: %d %b", $signed(opb_i), opb_i);
                $fdisplay(file, "Ctrl: %b", ctrl_i);
                $fdisplay(file, "dutO: %d %b", $signed(out_o[31:0]), out_o[31:0]);
                $fdisplay(file, "refO: %d %b\n", $signed(ref_result), ref_result);
            end
            total++;
        end
        $display("Correct: %d", correct);
        $display("Total  : %d", total);
        $finish();

    end

endmodule