`timescale 1ns/100ps
import typedefs::*;
import param::*;
import uni_divsqrt_cov_pkg::*;
import uni_divsqrt_score_pkg::*;
module uni_divsqrt2_test;
    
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

    event incorrect;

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


    int REPEATNUM;
    int p1_negrem;
    int m1_negrem;
    int p0_negrem;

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

    `ifdef INT_FST
        initial begin
            $dumpfile("uni_divsqrt2_int.fst");
            $dumpvars(0, dut);
        end
    `elsif FP_FST
        initial begin
            $dumpfile("uni_divsqrt2_fp.fst");
            $dumpvars(0, dut);
        end
    `elsif FST
        initial begin
            $dumpfile("uni_divsqrt2.fst");
            $dumpvars(0, dut);
        end
    `elsif FP_VCD
        initial begin
            $dumpfile("uni_divsqrt2_fp.vcd");
            $dumpvars(0, dut);
        end
    `elsif VCD
        initial begin
            $dumpfile("uni_divsqrt2.vcd");
            $dumpvars(0, dut);
        end
    `endif

    int i;
    int specialerror_count;
    int COUNT;
    int ENDCOUNT;
    int STEPCOUNT;
    int file;
    int correct;
    int total;
    bit isCorrect;
    string filename;


    initial begin
        `ifdef SPECIAL_ERROR
            REPEATNUM = 100;
        `else
            REPEATNUM = TESTNUM;
        `endif 

        $timeformat(-9, 4, " ns", 20);

        `ifndef MUL_SIM
            if ($value$plusargs("%s", filename)) begin
                file = $fopen($sformatf("test/tb_results/%s.txt", filename));
            end
            else begin
                file = $fopen("test/tb_results/uni_divsqrt2.txt");
            end
        `else
            file = $fopen("test/tb_results/uni_divsqrt2.txt");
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
        `elsif FP_SQRT
            COUNT       = 6;
            ENDCOUNT    = 10;
            STEPCOUNT   = 3;
        `elsif INT_OPS
            COUNT       = 0;
            ENDCOUNT    = 5;
            STEPCOUNT   = 1;
        `else
            COUNT       = 0;
            ENDCOUNT    = 11;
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

            repeat (REPEATNUM) begin : REPEAT_LOOP
                in_valid_i  = 0;
                valid_i     = 0;
                rst_n       = 0;
                @(negedge clk);
                rst_n       = 1;
                @(negedge clk);
                // void'(cov.randomize());

                valid_i = 1;
                `ifdef SPECIAL_ERROR
                    SpecialErrors(specialerror_count, cov.ctrl, cov.rm, cov.op_a, cov.op_b);
                `else
                    void'(cov.randomize());
                `endif 
                opa_i   = cov.op_a;
                opb_i   = cov.op_b;
                ctrl_i  = cov.ctrl;
                rm_i    = rm_t'(cov.rm);
                rnd_mode_i = fpnew_pkg::roundmode_e'(cov.rm);
                op_i    = (ctrl_i inside {4, 6}) ? fpnew_pkg::DIV : fpnew_pkg::SQRT;

                if (ctrl_i == 4) begin
                    bin64_ops_i = '{64'd0, {{32{1'b1}} ,opb_i[63], opb_i[59:52], opb_i[51 -: 23]}, {{32{1'b1}} ,opa_i[63], opa_i[59:52], opa_i[51 -: 23]}};
                    src_fmt_i   = fpnew_pkg::FP32;
                    dst_fmt_i   = fpnew_pkg::FP32;
                end
                else if (ctrl_i == 5) begin
                    bin64_ops_i = '{{{32{1'b1}} ,opa_i[63], opa_i[59:52], opa_i[51 -: 23]}, {{32{1'b1}} ,opa_i[63], opa_i[59:52], opa_i[51 -: 23]}, {{32{1'b1}} ,opa_i[63], opa_i[59:52], opa_i[51 -: 23]}};
                    src_fmt_i   = fpnew_pkg::FP32;
                    dst_fmt_i   = fpnew_pkg::FP32;
                end
                else if (ctrl_i == 7) begin
                    bin64_ops_i = '{opa_i, opa_i, opa_i};
                    src_fmt_i   = fpnew_pkg::FP64;
                    dst_fmt_i   = fpnew_pkg::FP64;
                end
                else begin
                    bin64_ops_i = '{64'd0, opb_i, opa_i};
                    src_fmt_i   = fpnew_pkg::FP64;
                    dst_fmt_i   = fpnew_pkg::FP64;
                end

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
                    -> incorrect;
                    `ifdef MUL_SIM
                        $display("TEST FAILED");
                        $display("Time: %-t", $time());
                        $display("Ctrl: %0b", ctrl_i);
                        $display("RM  : %0b", rm_i);
                        $display("dutF: %0b", flags_o);
                        $display("refF: %0b", ref_flags);
                        if (ctrl_i inside {4, 5}) begin
                            $display(" OpA: %s", score.ToReadableBinary(opa_i, SINGLE_WITH_UNDERSCORE));
                            if (ctrl_i == 4) $display(" OpB: %s", score.ToReadableBinary(opb_i, SINGLE_WITH_UNDERSCORE));
                            $display("dutO: %s", score.ToReadableBinary(out_o, SINGLE_WITH_UNDERSCORE));
                            $display("refO: %s\n", score.ToReadableBinary(ref_result, SINGLE_WITH_UNDERSCORE));
                        end
                        else if (ctrl_i inside {6, 7}) begin
                            $display(" OpA: %s %g", score.ToReadableBinary(opa_i, DOUBLE_WITH_UNDERSCORE), $bitstoreal(opa_i));
                            if (ctrl_i == 6) $display(" OpB: %s %g", score.ToReadableBinary(opb_i, DOUBLE_WITH_UNDERSCORE), $bitstoreal(opb_i));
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
                        if (ctrl_i inside {4, 5}) begin
                            $fdisplay(file, " OpA: %s", score.ToReadableBinary(opa_i, SINGLE_WITH_UNDERSCORE));
                            if (ctrl_i == 4) $fdisplay(file, " OpB: %s", score.ToReadableBinary(opb_i, SINGLE_WITH_UNDERSCORE));
                            $fdisplay(file, "dutO: %s", score.ToReadableBinary(out_o, SINGLE_WITH_UNDERSCORE));
                            $fdisplay(file, "refO: %s\n", score.ToReadableBinary(ref_result, SINGLE_WITH_UNDERSCORE));
                        end
                        else if (ctrl_i inside {6, 7}) begin
                            $fdisplay(file, " OpA: %s %g", score.ToReadableBinary(opa_i, DOUBLE_WITH_UNDERSCORE), $bitstoreal(opa_i));
                            if (ctrl_i == 6) $fdisplay(file, " OpB: %s %g", score.ToReadableBinary(opb_i, DOUBLE_WITH_UNDERSCORE), $bitstoreal(opb_i));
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

                // p1_negrem += dut.div.iterator.remP1_quo;
                // m1_negrem += dut.div.iterator.remM1_quo;
                // p0_negrem += dut.div.iterator.rem_quo;
                specialerror_count++;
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

        // $display("P1 = %d", p1_negrem);
        // $display("M1 = %d", m1_negrem);
        // $display("P0 = %d", p0_negrem);
        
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

    task automatic SpecialErrors (  input  int       count,
                                    output bit [4:0] ctrl, 
                                    output bit [2:0] rm,
                                    output longint opa,
                                    output longint opb
                                    );
        case (count) inside
            [0 : 4]: begin
                opa   = 64'h3fb04297594f8e8;
                opb   = 64'h7fd04297594f8e8;
                ctrl  = 6;
                rm    = 3'(count % 5);
            end 
            [5 : 9]: begin
                opa   = 64'h3fbe99a793f9c4a8;
                opb   = 64'h7fde99a793f9c4a8;
                ctrl  = 6;
                rm    = 3'(count % 5);
            end 
            [10 : 14]: begin
                opa   = 64'h0000000000000001;
                opb   = 64'h0000000000000001;
                ctrl  = 7;
                rm    = 3'(count % 5);
            end 
            [15 : 19]: begin
                opa   = 64'h0010000000000000;
                opb   = 64'h0010000000000000;
                ctrl  = 7;
                rm    = 3'(count % 5);
            end 
            [20 : 24]: begin
                opa   = 64'h3ff0000000000000;
                opb   = 64'h3ff0000000000000;
                ctrl  = 7;
                rm    = 3'(count % 5);
            end 
            [25 : 29]: begin
                opa   = 64'h00015f94b0040000;
                opb   = 64'h00015f94b0040000;
                ctrl  = 7;
                rm    = 3'(count % 5);
            end 
            [30 : 34]: begin
                opa   = 64'h00000000668b9824;
                opb   = 64'h00000000668b9824;
                ctrl  = 7;
                rm    = 3'(count % 5);
            end 
            [35 : 39]: begin
                opa   = 64'h00015f94b0040000;
                opb   = 64'h00015f94b0040000;
                ctrl  = 7;
                rm    = 3'(count % 5);
            end 
            [40 : 44]: begin
                opa   = 64'h227127f90c3b9090;
                opb   = 64'h227127f90c3b9090;
                ctrl  = 7;
                rm    = 3'(count % 5);
            end 
            // 0: begin
            //     opa   = 64'b0_00000000000_1111001001000101010110000111110110111001011011010011;
            //     opb   = 64'b1_00001111010_1111110110000001111000000001001101110101100000110110;
            //     ctrl  = 6;
            //     rm    = (3'b000);
            // end 
            // 1: begin
            //     opa   = 64'b0_01000011010_1001111010110001100100100010000111100110001110001111;
            //     opb   = 64'b0_00001000101_1110010001010111011110100011000111000101011100101010;
            //     ctrl  = 6;
            //     rm    = (3'b011);
            // end
            // 2: begin
            //     opa   = 64'b1_11111111110_1111111111111111111111111111111111111111111111111111;
            //     opb   = 64'b0_11010111001_1100110010000111111011001111010011100001001010110111;
            //     ctrl  = 6;
            //     rm    = (3'b010);
            // end
            // 3: begin
            //     opa   = 64'b1_10011111010_1111000001101111011001110101000001011110110110011111;
            //     opb   = 64'b0_11101010010_0001000111001010001010110110000010110000010011100010;
            //     ctrl  = 6;
            //     rm    = (3'b011);
            // end
            // 4: begin
            //     opa   = 64'b0_11101110111_0000000000000000011101111001111001101011101000101101;
            //     opb   = 64'b1_11111111110_1111111111111111111111111111111111111111111111111111;
            //     ctrl  = 3'b110;
            //     rm    = (3'b100);
            // end
            // 5: begin
            //     opa   = 64'b0_10001110110_1011010111010111000101000000011111000101110010010010;
            //     opb   = 64'b1_00110011010_1111101110100000010111110011011111100011001000001100;
            //     ctrl  = 3'b110;
            //     rm    = (3'b100);
            // end
            // 6: begin
            //     opa   = 64'b0_10001100011_0000010001110111100011011100010100111100010110110011;
            //     opb   = 64'b1_10110111111_1111110101001011101001011110001000010000010111100111;
            //     ctrl  = 3'b110;
            //     rm    = (3'b100);
            // end
            // 7: begin
            //     opa   = 64'b0_11100001001_0000000000000000000111100110100100001001100110010111;
            //     opb   = 64'b0_11111111110_1111111111111111111111111111111111111111111111111111;
            //     ctrl  = 3'b110;
            //     rm    = (3'b000);
            // end
            // 8: begin
            //     opa   = 64'b1_10110011010_0110101010011011101011000101100010010110010110010110;
            //     opb   = 64'b1_00110011010_1111101110100000010111110011011111100011001000001100;
            //     ctrl  = 3'b110;
            //     rm    = (3'b100);
            // end
            // 9: begin
            //     opa   = 64'b0_01011111101_0011010001111100110000101000110000011011001101110001;
            //     opb   = 64'b1_10001001011_0000000000101001001110110001110100111011111110001001;
            //     ctrl  = 3'b110;
            //     rm    = (3'b010);
            // end
            // 10: begin
            //     opa   = 64'b1_00110110111_0011001101000011101001011000100011010111101011010100;
            //     opb   = 64'b1_10110110110_1101001000011000011111001011010011111101001110111001;
            //     ctrl  = 3'b110;
            //     rm    = (3'b010);
            // end
            // 11: begin
            //     opa   = 64'b1_000_11111110_11111111111111111111111_00000000000000000000000000000;
            //     opb   = 64'b1_000_11110111_00100010110001010001000_00000000000000000000000000000;
            //     ctrl  = 3'b100;
            //     rm    = (3'b011);
            // end
            // 12: begin
            //     opa   = 64'b0_000_00000000_00110111001011111111100_00000000000000000000000000000;
            //     opb   = 64'b0_000_00000000_00011011100101111111110_00000000000000000000000000000;
            //     ctrl  = 3'b100;
            //     rm    = (3'b001);
            // end
            // 13: begin
            //     opa   = 64'b0_000_00101111_00101111101011101110110_00000000000000000000000000000;
            //     opb   = 64'b0_000_11001000_01010101001000111010011_00000000000000000000000000000;
            //     ctrl  = 3'b100;
            //     rm    = (3'b100);
            // end
            // 14: begin
            //     opa   = 64'b0_000_00010111_11000000111110011010010_00000000000000000000000000000;
            //     opb   = 64'b0_000_10100011_10011110001001001110011_00000000000000000000000000000;
            //     ctrl  = 3'b100;
            //     rm    = (3'b010);
            // end
            // 15: begin
            //     opa   = 64'b0_000_01010111_01011111111010111001000_00000000000000000000000000000;
            //     opb   = 64'b0_000_11011001_11000001110010111101001_00000000000000000000000000000;
            //     ctrl  = 3'b100;
            //     rm    = (3'b000);
            // end
            // 16: begin
            //     opa   = 64'b0_000_00000000_00100000111101010111101_00000000000000000000000000000;
            //     opb   = 64'b1_000_00000000_01110000010100000000000_00000000000000000000000000000;
            //     ctrl  = 3'b100;
            //     rm    = (3'b010);
            // end
            // 17: begin
            //     opa   = 64'b0_000_11111110_11111111111111111111111_00000000000000000000000000000;
            //     opb   = 64'b0_000_10001000_01001011100000000000000_00000000000000000000000000000;
            //     ctrl  = 3'b100;
            //     rm    = (3'b001);
            // end
            // 18: begin
            //     opa   = 64'b0_000_00000000_00111010111001000110111_00000000000000000000000000000;
            //     opb   = 64'b0_000_00000000_00000000000000000000100_00000000000000000000000000000;
            //     ctrl  = 3'b100;
            //     rm    = (3'b000);
            // end
            // 19: begin
            //     opa   = 64'b0_000_11111110_11111111111111111111111_00000000000000000000000000000;
            //     opb   = 64'b1_000_10111010_00000000110011100111100_00000000000000000000000000000;
            //     ctrl  = 3'b100;
            //     rm    = (3'b001);
            // end
            default: begin
                opa   = 64'b0_00010100111_1110110010100111101111001000011111000111111011101110;
                opb   = 64'b0_10010011100_0100111000110110001111001010010001100111000100110001;
                ctrl  = 6;
                rm    = (3'b100);
            end
        endcase
    endtask //automatic

endmodule