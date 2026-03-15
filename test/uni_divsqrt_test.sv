`timescale 1ns/100ps
import typedefs::*;
import param::*;
import uni_divsqrt_cov_pkg::*;
import uni_divsqrt_score_pkg::*;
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

    uni_divsqrt_cov     cov = new();
    uni_divsqrt_score score = new();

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

        $timeformat(-9, 4, "ns", 20);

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

        for (int i = 0; i < 1; i++) begin : FOR_LOOP
            
            cov.constraint_mode(0);
            case (i)
                0:  cov.int_div.constraint_mode(1);
                1:  cov.int_rem.constraint_mode(1); 
                2:  cov.uint_div.constraint_mode(1);
                3:  cov.uint_rem.constraint_mode(1); 
                4:  cov.fp32_div.constraint_mode(1); 
                5:  cov.fp32_sqrt.constraint_mode(1); 
                6:  cov.fp64_div.constraint_mode(1); 
                7:  cov.fp64_sqrt.constraint_mode(1); 
                8:  cov.int_only.constraint_mode(1); 
                9:  cov.s_only.constraint_mode(1); 
                10: cov.d_only.constraint_mode(1); 
                11: cov.all.constraint_mode(1); 
            endcase

            repeat (TESTNUM) begin : REPEAT_LOOP
                void'(cov.randomize());
                @(negedge clk);

                valid_i = 1;
                opa_i   = cov.op_a;
                opb_i   = cov.op_b;
                ctrl_i  = cov.ctrl;
                // opa_i   = 31'($urandom);
                // opb_i   = 31'($urandom);
                // opa_i   = $urandom_range(10);
                // opb_i   = $urandom_range(1, 10);
                // opa_i   = $urandom_range(1000);
                // opb_i   = $urandom_range(1, 1000);
                ref_result = GetIntRef(ctrl_i, opa_i, opb_i);

                @(posedge(~clk && valid_o));
                isCorrect  = out_o[31:0] == ref_result;

                cov.sample(out_o, flags_o);
                score.check(ctrl_i, isCorrect);

                assert(isCorrect) begin
                end
                else begin
                    $fdisplay(file, "Time: %t", $time());
                    $fdisplay(file, " OpA: %d %b", $signed(opa_i[31:0]), opa_i);
                    $fdisplay(file, " OpB: %d %b", $signed(opb_i[31:0]), opb_i);
                    $fdisplay(file, "Ctrl: %b", ctrl_i);
                    $fdisplay(file, "dutO: %d %b", $signed(out_o[31:0]), out_o[31:0]);
                    $fdisplay(file, "refO: %d %b\n", $signed(ref_result), ref_result);
                end
            end     : REPEAT_LOOP

            case (i)
                0 : $display("INT32 DIVISION");
                1 : $display("INT32 REMAINDER");
                2 : $display("UINT32 DIVISION");
                3 : $display("UINT32 REMAINDER");
                4 : $display("SINGLE-PRECISION FP DIVISION");
                5 : $display("SINGLE-PRECISION FP SQUARE ROOT");
                6 : $display("DOUBLE-PRECISION FP DIVISION");
                7 : $display("DOUBLE-PRECISION FP SQUARE ROOT");
                8 : $display("RANDOM INTEGER OPERATIONS DONE");
                9 : $display("RANDOM SINGLE-PRECISION FP OPERATIONS DONE");
                10: $display("RANDOM DOUBLE-PRECISION FP OPERATIONS DONE");
                11: $display("RANDOM OPERATIONS DONE\n");
            endcase

        end : FOR_LOOP

        $fclose(file);
        @(posedge clk);
        @(posedge clk);
        score.print_summary();
        cov.print_cover(MIN_COVER, 0);
        $finish();
        $finish();

    end

    function int GetIntRef (input bit [2:0] ctrl_i, input int opa_i, input int opb_i);
        case (ctrl_i)
            0: begin
                if (opb_i == 0) begin
                    return -1;
                end
                else if (($signed(opa_i) == -2**31) && ($signed(opb_i) == -1)) begin
                    return opa_i;
                end
                else begin
                    return $signed(opa_i) / $signed(opb_i);
                end   
            end 
            1: begin
                if (opb_i == 0) begin
                    return opa_i;
                end
                else if (($signed(opa_i) == -2**31) && ($signed(opb_i) == -1)) begin
                    return 0;
                end
                else begin
                    return $signed(opa_i) % $signed(opb_i);
                end   
            end 
            2: begin
                if (opb_i == 0) begin
                    return 2**32 - 1;
                end
                else begin
                    return $unsigned(opa_i) / $unsigned(opb_i); 
                end   
            end 
            3: begin
                if (opb_i == 0) begin
                    return opa_i;
                end
                else begin
                    return $unsigned(opa_i) % $unsigned(opb_i); 
                end   
            end 

            default: return 0;
        endcase
        
    endfunction

endmodule