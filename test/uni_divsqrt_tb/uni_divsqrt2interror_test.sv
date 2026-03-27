`timescale 1ns/100ps
import typedefs::*;
import param::*;
import uni_divsqrt_cov_pkg::*;
import uni_divsqrt_score_pkg::*;
module uni_divsqrt2interror_test;
    
    bit        clk;
    bit        clk_ref;
    bit        rst_n;
    bit        valid_i;
    bit [63:0] opa_i;
    bit [63:0] opb_i;
    bit [ 2:0] ctrl_i;
    rm_t         rm_i;
    bit [63:0] out_o;
    bit [ 4:0] flags_o;
    bit        valid_o;

    // Reference Model Signals
    bit [2:0][63:0]         bin64_ops_i;
    fpnew_pkg::roundmode_e  rnd_mode_i;
    fpnew_pkg::operation_e  op_i;
    bit                     op_mod_i;
    fpnew_pkg::fp_format_e  src_fmt_i;
    fpnew_pkg::fp_format_e  dst_fmt_i;
    bit      [63:0]         ref_result64;
    bit      [63:0]         ref_result;
    bit                     in_valid_i;
    bit                     valid_o_ref;
    fpnew_pkg::status_t     ref_flags64;
    bit      [ 4:0]         ref_flags;


    uni_divsqrt_cov     cov = new();
    uni_divsqrt_score score = new();

    uni_divsqrt dut (.*);

    fpnew_top #(
        .Features       ( fpnew_pkg::RV64D          ),
        .Implementation ( fpnew_pkg::DEFAULT_NOREGS ),
        .TagType        ( logic                     )
    ) ref_mod64 (
        .clk_i(clk_ref),
        .rst_ni(rst_n),
        .operands_i(bin64_ops_i),
        .rnd_mode_i(rnd_mode_i),
        .op_i(op_i),
        .op_mod_i(0),
        .src_fmt_i(src_fmt_i),
        .dst_fmt_i(dst_fmt_i),
        .in_valid_i(in_valid_i),
        .result_o(ref_result64),
        .status_o(ref_flags64),
        .out_valid_o(valid_o_ref)
    );

    initial begin
        clk = 0;
        forever #8 clk = ~clk;
    end

    initial begin
        clk_ref = 0;
        forever #1 clk_ref = ~clk_ref;
    end

    `ifdef INT_ONLY
        initial begin
            $dumpfile("uni_divsqrt2_interror.vcd");
            $dumpvars(0, dut);
        end
    `elsif VCD
        initial begin
            $dumpfile("uni_divsqrt2_error.vcd");
            $dumpvars(0, dut);
        end
    `endif

    int i;
    int COUNT;
    int ENDCOUNT;
    int STEPCOUNT;
    int file;
    int correct;
    int total;
    bit isCorrect;
    int icount;
    initial begin

        $timeformat(-9, 4, " ns", 20);

        `ifdef INT_ONLY
            file = $fopen("test/tb_results/uni_divsqrt2_interror.txt");
        `else
            file = $fopen("test/tb_results/uni_divsqrt2_error.txt");
        `endif

        `ifdef INT_DIV
            COUNT       = 0;
            ENDCOUNT    = 1;
            STEPCOUNT   = 1;
        `elsif INT_REM
            COUNT       = 1;
            ENDCOUNT    = 2;
            STEPCOUNT   = 1;
        `elsif UINT_DIV
            COUNT       = 2;
            ENDCOUNT    = 3;
            STEPCOUNT   = 1;
        `elsif UINT_REM
            COUNT       = 3;
            ENDCOUNT    = 4;
            STEPCOUNT   = 1;
        `elsif UINT_OPS
            COUNT       = 2;
            ENDCOUNT    = 4;
            STEPCOUNT   = 1;
        `elsif FP32_DIV
            COUNT       = 5;
            ENDCOUNT    = 6;
            STEPCOUNT   = 1;
        `elsif FP32_SQRT
            COUNT       = 6;
            ENDCOUNT    = 7;
            STEPCOUNT   = 1;
        `elsif FP64_DIV
            COUNT       = 8;
            ENDCOUNT    = 9;
            STEPCOUNT   = 1;
        `elsif FP64_SQRT
            COUNT       = 9;
            ENDCOUNT    = 10;
            STEPCOUNT   = 1;
        `elsif FP_DIV
            COUNT       = 5;
            ENDCOUNT    = 9;
            STEPCOUNT   = 3;
        `else
            COUNT       = 0;
            ENDCOUNT    = 5;
            STEPCOUNT   = 1;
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

        for (i = COUNT; i < ENDCOUNT; i+= STEPCOUNT) begin : FOR_LOOP
            
            cov.constraint_mode(0);
            case (i)
                0:  cov.int_div.constraint_mode(1);
                1:  cov.int_rem.constraint_mode(1); 
                2:  cov.uint_div.constraint_mode(1);
                3:  cov.uint_rem.constraint_mode(1); 
                4:  cov.int_only.constraint_mode(1); 
                5:  cov.fp32_div.constraint_mode(1); 
                6:  cov.fp32_sqrt.constraint_mode(1); 
                7:  cov.s_only.constraint_mode(1); 
                8:  cov.fp64_div.constraint_mode(1); 
                9:  cov.fp64_sqrt.constraint_mode(1); 
                10: cov.d_only.constraint_mode(1); 
                11: cov.all.constraint_mode(1); 
            endcase

            repeat (10) begin : REPEAT_LOOP
                in_valid_i  = 0;
                valid_i     = 0;
                rst_n       = 0;
                @(negedge clk);
                rst_n       = 1;
                @(negedge clk);
                void'(cov.randomize());
                if (cov.ctrl inside {4, 5}) begin
                    bin64_ops_i = '{64'd0, {32'd0 ,cov.op_b[63], cov.op_b[59:52], cov.op_b[51 -: 23]}, {32'd0 ,cov.op_a[63], cov.op_a[59:52], cov.op_a[51 -: 23]}};
                    src_fmt_i   = fpnew_pkg::FP32;
                    dst_fmt_i   = fpnew_pkg::FP32;
                end
                else begin
                    bin64_ops_i = '{64'd0, cov.op_b, cov.op_a};
                    src_fmt_i   = fpnew_pkg::FP64;
                    dst_fmt_i   = fpnew_pkg::FP64;
                end

                valid_i = 1;
                case (icount)
                    0: begin
                        opa_i   = 32'h5555_5555;
                        opb_i   = 32'hAAAA_AAAB;
                        ctrl_i  = 0;
                    end 
                    1: begin
                        opa_i   = 32'h0000_B505;
                        opb_i   = 32'hFFFF_FFFD;
                        ctrl_i  = 0;
                    end
                    2: begin
                        opa_i   = 32'h6666_6666;
                        opb_i   = 32'h3333_3333;
                        ctrl_i  = 0;
                    end
                    3: begin
                        opa_i   = 32'h5555_5554;
                        opb_i   = 32'h0000_0003;
                        ctrl_i  = 0;
                    end
                    4: begin
                        opa_i   = 32'h0000_B505;
                        opb_i   = 32'h0000_0003;
                        ctrl_i  = 0;
                    end
                    5: begin
                        opa_i   = 32'h0000_0006;
                        opb_i   = 32'h0000_0003;
                        ctrl_i  = 2;
                    end
                    6: begin
                        opa_i   = 64'b0000000000000000000000000000000000000000000000001100001001000110;
                        opb_i   = 64'b0000000000000000000000000000000000000000000000000100000011000010;
                        ctrl_i  = 0;
                    end
                endcase
                rm_i    = rm_t'(cov.rm);
                rnd_mode_i = fpnew_pkg::roundmode_e'(cov.rm);
                op_i    = (cov.ctrl inside {4, 6}) ? fpnew_pkg::DIV : fpnew_pkg::SQRT;

                icount++;

                in_valid_i = 1;
                
                @(posedge(~clk && valid_o));
                if (ctrl_i inside {4, 5}) begin
                    ref_result  = {ref_result64[31], 3'b111, ref_result64[30:23], ref_result64[22:0], 29'd0};
                    ref_flags   = ref_flags64;
                end
                else if (ctrl_i inside {6, 7}) begin
                    ref_result  = ref_result64;
                    ref_flags   = ref_flags64;
                end
                else begin
                    ref_result  = GetIntRef(ctrl_i, opa_i[31:0], opb_i[31:0]);
                    ref_flags   = 0;
                end

                if (ctrl_i inside {6, 7}) begin
                    isCorrect  = (out_o == ref_result) && (flags_o == ref_flags);
                end
                else if (ctrl_i inside {4, 5}) begin
                    isCorrect  = ({out_o[63], out_o[59:52], out_o[51-:23]} == ref_result64[31:0]) && (flags_o == ref_flags);
                end
                else begin
                    isCorrect  = out_o[31:0] == ref_result[31:0];
                end

                cov.sample(out_o, flags_o);
                score.check(ctrl_i, isCorrect);

                assert(isCorrect) begin
                end
                else begin
                    `ifdef MUL_SIM
                        $display("Time: %-t", $time());
                        $display("Ctrl: %0b", ctrl_i);
                        $display("RM  : %0b", rm_i);
                        $display("dutF: %0b", flags_o);
                        $display("refF: %0b", ref_flags);
                        if (cov.ctrl inside {4, 5}) begin
                            $display(" OpA: %s", score.ToReadableBinary(opa_i, SINGLE_WITH_UNDERSCORE));
                            $display(" OpB: %s", score.ToReadableBinary(opb_i, SINGLE_WITH_UNDERSCORE));
                            $display("dutO: %s", score.ToReadableBinary(out_o, SINGLE_WITH_UNDERSCORE));
                            $display("refO: %s\n", score.ToReadableBinary(ref_result, SINGLE_WITH_UNDERSCORE));
                        end
                        else if (cov.ctrl inside {6, 7}) begin
                            $display(" OpA: %s %g", score.ToReadableBinary(opa_i, DOUBLE_WITH_UNDERSCORE), $bitstoreal(opa_i));
                            $display(" OpB: %s %g", score.ToReadableBinary(opb_i, DOUBLE_WITH_UNDERSCORE), $bitstoreal(opb_i));
                            $display("dutO: %s %g", score.ToReadableBinary(out_o, DOUBLE_WITH_UNDERSCORE), $bitstoreal(out_o));
                            $display("refO: %s %g\n", score.ToReadableBinary(ref_result, DOUBLE_WITH_UNDERSCORE), $bitstoreal(ref_result));
                        end
                        else if (ctrl_i inside {[0:1]}) begin
                            $display(" OpA: %11d %b", $signed(opa_i[31:0]), opa_i);
                            $display(" OpB: %11d %b", $signed(opb_i[31:0]), opb_i);
                            $display("dutO: %11d %b", $signed(out_o[31:0]), out_o[31:0]);
                            $display("refO: %11d %b\n", $signed(ref_result[31:0]), ref_result[31:0]);
                        end
                        else begin
                            $display(" OpA: %11d %b", $unsigned(opa_i[31:0]), opa_i);
                            $display(" OpB: %11d %b", $unsigned(opb_i[31:0]), opb_i);
                            $display("dutO: %11d %b", $unsigned(out_o[31:0]), out_o[31:0]);
                            $display("refO: %11d %b\n", $unsigned(ref_result[31:0]), ref_result[31:0]);
                        end
                        
                    `else
                        $fdisplay(file, "Time: %-t", $time());
                        $fdisplay(file, "Ctrl: %0b", ctrl_i);
                        $fdisplay(file, "RM  : %0b", rm_i);
                        $fdisplay(file, "dutF: %0b", flags_o);
                        $fdisplay(file, "refF: %0b", ref_flags);
                        if (cov.ctrl inside {4, 5}) begin
                            $fdisplay(file, " OpA: %s", score.ToReadableBinary(opa_i, SINGLE_WITH_UNDERSCORE));
                            $fdisplay(file, " OpB: %s", score.ToReadableBinary(opb_i, SINGLE_WITH_UNDERSCORE));
                            $fdisplay(file, "dutO: %s", score.ToReadableBinary(out_o, SINGLE_WITH_UNDERSCORE));
                            $fdisplay(file, "refO: %s\n", score.ToReadableBinary(ref_result, SINGLE_WITH_UNDERSCORE));
                        end
                        else if (cov.ctrl inside {6, 7}) begin
                            $fdisplay(file, " OpA: %s %g", score.ToReadableBinary(opa_i, DOUBLE_WITH_UNDERSCORE), $bitstoreal(opa_i));
                            $fdisplay(file, " OpB: %s %g", score.ToReadableBinary(opb_i, DOUBLE_WITH_UNDERSCORE), $bitstoreal(opb_i));
                            $fdisplay(file, "dutO: %s %g", score.ToReadableBinary(out_o, DOUBLE_WITH_UNDERSCORE), $bitstoreal(out_o));
                            $fdisplay(file, "refO: %s %g\n", score.ToReadableBinary(ref_result, DOUBLE_WITH_UNDERSCORE), $bitstoreal(ref_result));
                        end
                        else if (ctrl_i inside {[0:1]}) begin
                            $fdisplay(file, " OpA: %11d %b", $signed(opa_i[31:0]), opa_i);
                            $fdisplay(file, " OpB: %11d %b", $signed(opb_i[31:0]), opb_i);
                            $fdisplay(file, "dutO: %11d %b", $signed(out_o[31:0]), out_o[31:0]);
                            $fdisplay(file, "refO: %11d %b\n", $signed(ref_result[31:0]), ref_result[31:0]);
                        end
                        else begin
                            $fdisplay(file, " OpA: %11d %b", $unsigned(opa_i[31:0]), opa_i);
                            $fdisplay(file, " OpB: %11d %b", $unsigned(opb_i[31:0]), opb_i);
                            $fdisplay(file, "dutO: %11d %b", $unsigned(out_o[31:0]), out_o[31:0]);
                            $fdisplay(file, "refO: %11d %b\n", $unsigned(ref_result[31:0]), ref_result[31:0]);
                        end
                    `endif
                end
                @(negedge clk);
            end     : REPEAT_LOOP

            case (i)
                0 : $display("INT32 DIVISION");
                1 : $display("INT32 REMAINDER");
                2 : $display("UINT32 DIVISION");
                3 : $display("UINT32 REMAINDER");
                4 : $display("RANDOM INTEGER OPERATIONS DONE");
                5 : $display("SINGLE-PRECISION FP DIVISION");
                6 : $display("SINGLE-PRECISION FP SQUARE ROOT");
                7 : $display("RANDOM SINGLE-PRECISION FP OPERATIONS DONE");
                8 : $display("DOUBLE-PRECISION FP DIVISION");
                9 : $display("DOUBLE-PRECISION FP SQUARE ROOT");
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