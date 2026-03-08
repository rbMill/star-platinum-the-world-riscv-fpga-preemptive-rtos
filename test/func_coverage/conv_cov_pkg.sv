`ifdef VERILATOR
    `include "test/base_class/new_cover_pkg.sv"
    `include "include/param.sv"
    `include "include/typedefs.sv"
`endif 


package conv_cov_pkg;
    
    import typedefs::*;
    import new_cover_pkg::*;
    import param::MIN_COVER;

    class conv_cov extends new_cover_class;

        localparam INT_TYPE     = 2;    // Unsigned and Signed Int 
        localparam INT_OP       = 2;    // To Single and To Double
        localparam INT_CAT      = 3;    // Normal, Corner, Zero

        localparam FP_TYPE      = 2;    // Single and Double
        localparam FP_OP        = 3;    // To Uint, To Int, To Single/Double
        localparam FP_RM        = 5;
        localparam FP_OPCAT_I   = 7;
        localparam FP_OPCAT_O   = 9;
        localparam FP_SIGNS     = 2;

        localparam INT_DIV  = 3;
        localparam FP_DIV   = 9;

        int int_cov_array_i[INT_TYPE][INT_OP][INT_CAT];
        int int_cov_array_o[INT_TYPE][FP_OPCAT_O];
        int fp_cov_array_i[FP_TYPE][FP_OP][FP_RM][FP_OPCAT_I][FP_SIGNS];
        int fp_cov_array_o[FP_TYPE][FP_OP][FP_RM][FP_OPCAT_O];

        bit int_type;
        bit int_op;

        /*
            0 - 10_000 ->    Int To Single
            1 - 10_001 ->    Int To Double
            2 - 10_010 ->   UInt To Single
            3 - 10_011 ->   UInt To Double
            4 - 10_100 -> Single To Int
            5 - 10_101 -> Single To UInt
            6 - 11_000 -> Single To Double
            7 - 10_110 -> Double To Int
            8 - 10_111 -> Double To UInt
            9 - 11_001 -> Double To Single
        */

        // String Arrays for each Category
        string op_mode_category[] = '{
            "TO INT",
            "TO UINT",
            "TO SINGLE/DOUBLE"
        };

        constraint int_only {
            ctrl inside {[0:3]};
        }
        constraint s_only {
            ctrl inside {[4:6]};
        }
        constraint d_only {
            ctrl inside {[7:9]};
        }
        constraint all {
            ctrl inside {[0:9]}; 
        }
        constraint i2f_s {
            ctrl inside {[0:1]};
        }

        function new();
            super.new();
            foreach(int_cov_array_i[itype, mode, category]) begin
                if (itype == 1 && category == 1) begin
                    int_cov_array_i[itype][mode][category] = MIN_COVER;
                end
                else begin
                    int_cov_array_i[itype][mode][category] = 0;
                end
            end
            foreach(int_cov_array_o[itype, category]) begin
                int_cov_array_o[itype][category] = 0;
            end
            foreach(fp_cov_array_i[isDouble, mode, round, category, sign]) begin
                fp_cov_array_i[isDouble][mode][round][category][sign] = 0;
            end
            foreach(fp_cov_array_o[isDouble, mode, round, category]) begin
                if (mode inside {0, 1} && category > 2) begin
                    fp_cov_array_o[isDouble][mode][round][category] = MIN_COVER;
                end
                else begin
                    fp_cov_array_o[isDouble][mode][round][category] = 0;
                end
            end
        endfunction

        function void post_randomize();
            if (ctrl inside {[7:9]}) begin
                fp_manual_randomize(ctrl inside {[7:9]}, FP_DIV);
                fpd_counter += 1; 
            end
            else if (ctrl inside {[4:6]}) begin
                fp_manual_randomize(ctrl inside {[7:9]}, FP_DIV);
                fps_counter += 1; 
            end
            else begin
                int_counter += 1; 
                int_manual_randomize(INT_DIV);
            end
        endfunction

        function void sample(bit [63:0] dut_out, bit [3:0] flags);
            categorize(dut_out, flags);

            if(ctrl inside {[0:3]}) begin
                int_type     = ctrl inside {2, 3};                       // if 1 -> Unsigned Int
                int_op       = ctrl inside {1, 3};
                int_cat_i    = WhichIntCategory_i();
                int_cov_array_i[int_type][int_op][int_cat_i]++;
            end
            else begin
                isDouble     = ctrl inside {[7:9]};
                op_mode      = WhichFPOpMode();
                fp_cat_b     = WhichFPCategory_i(isDouble, 0);
                fp_sign_cat  = op_b[63];
                fp_cov_array_i[isDouble][op_mode][rm][fp_cat_b][fp_sign_cat]++;
            end

            if (ctrl inside {4, 5, 7, 8}) begin
                isDouble     = ctrl inside {7, 8};
                op_mode      = WhichFPOpMode();
                int_cat_o    = WhichIntCategory_o();
                fp_cov_array_o[isDouble][op_mode][rm][int_cat_o]++;
            end
            else if (ctrl inside {[0:3]}) begin
                isDouble     = ctrl inside {1, 3};
                int_type     = ctrl inside {2, 3};                       // if 1 -> Unsigned Int
                fp_cat_o     = WhichFPCategory_o(isDouble); 
                int_cov_array_o[int_type][fp_cat_o]++;
            end
            else begin
                isDouble     = ctrl == 6;
                op_mode      = WhichFPOpMode();
                fp_cat_o     = WhichFPCategory_o(isDouble); 
                fp_cov_array_o[isDouble][op_mode][rm][fp_cat_o]++;
            end

        endfunction

        function void categorize(bit [63:0] dut_out, bit [3:0] flags);
            
            // Input Category
            if (ctrl inside {[0:3]}) begin
                int_norm_b      = IsIntNormal(intB);
                int_zero_b      = intB == 0;
                int_corner_b    = IsIntCornerCase(intB, (ctrl inside {0, 1}));
            end
            else if (ctrl inside {[4:6]}) begin
                fp_norm_b       = IsSingleNormal(op_b);
                fp_subnorm_b    = IsSingleSubnormal(op_b);
                fp_zero_b       = IsSingleZero(op_b);
                fp_s_corner_b   = IsSingleCornerCase(op_b);
                fp_s_qnan_b     = IsSingleQNAN(op_b);
                fp_s_snan_b     = IsSingleSNAN(op_b);
                fp_s_inf_b      = IsSingleInf(op_b);
            end
            else begin
                fp_norm_b       = IsDoubleNormal(op_b);
                fp_subnorm_b    = IsDoubleSubnormal(op_b);
                fp_zero_b       = IsDoubleZero(op_b);
                fp_d_corner_b   = IsDoubleCornerCase(op_b);
                fp_d_qnan_b     = IsDoubleQNAN(op_b);
                fp_d_snan_b     = IsDoubleSNAN(op_b);
                fp_d_inf_b      = IsDoubleInf(op_b);
            end

            // Output Category
            if (ctrl inside {4, 5, 7, 8}) begin
                int_normal_o    = IsIntNormal(dut_out[31:0]);
                int_zero_o      = dut_out[31:0] == 0;
                int_corner_o    = IsIntCornerCase(dut_out[31:0], ctrl inside {4, 7});
            end
            else if (ctrl inside {0, 2, 9}) begin
                fp_norm_o       = IsSingleNormal(dut_out);
                fp_subnorm_o    = IsSingleSubnormal(dut_out);
                fp_zero_o       = IsSingleZero(dut_out);
                fp_s_corner_o   = IsSingleCornerCase(dut_out);
                fp_s_cnan_o     = IsSingleCNAN(dut_out);
                fp_invalid      = flags[3];
                fp_overflow     = flags[2];
                fp_underflow    = flags[1];
                fp_inexact      = flags[0];
            end
            else begin
                fp_norm_o       = IsDoubleNormal(dut_out);
                fp_subnorm_o    = IsDoubleSubnormal(dut_out);
                fp_zero_o       = IsDoubleZero(dut_out);
                fp_d_corner_o   = IsDoubleCornerCase(dut_out);
                fp_d_cnan_o     = IsDoubleCNAN(dut_out);
                fp_invalid      = flags[3];
                fp_overflow     = flags[2];
                fp_underflow    = flags[1];
                fp_inexact      = flags[0];                
            end
            
        endfunction

        function void print_cover(int min_cover = MIN_COVER, bit displayCovPoints = 0);

            void'(isCovered(min_cover));
            $display("\n*************************************");
            $display("****                             ****");
            $display("****       COVERAGE RESULT       ****");
            $display("****                             ****");
            $display("*************************************");
            $display("****                             ****");
            $display("****   INTEGER = %5.2f%%         ****", int_cov_percent);
            $display("****     Input = %4d of %4d    ****", int_covered_count_i, int_total_count_i);
            $display("****    Output = %4d of %4d    ****", int_covered_count_o, int_total_count_o);
            $display("****                             ****");
            $display("****   SINGLE  = %5.2f%%          ****", fps_cov_percent);
            $display("****     Input = %4d of %4d    ****", fps_covered_count_i, fp_total_count_i/2);
            $display("****    Output = %4d of %4d    ****", fps_covered_count_o, fp_total_count_o/2);
            $display("****                             ****");
            $display("****   DOUBLE  = %5.2f%%          ****", fpd_cov_percent);
            $display("****     Input = %4d of %4d    ****", fpd_covered_count_i, fp_total_count_i/2);
            $display("****    Output = %4d of %4d    ****", fpd_covered_count_o, fp_total_count_o/2);
            $display("****                             ****");
            $display("*************************************");

            if (displayCovPoints) begin
                $display("\n*************************************");
                $display("****         COVERPOINTS         ****");
                $display("*************************************");
                $display("   INTEGER_i");
                for (int itype = 0; itype < INT_TYPE; itype++) begin
                    $display("       %s", itype ? "UINT" : "INT");
                    for(int mode = 0; mode < INT_OP; mode++) begin
                        $display("           %s", mode ? "To Double" : "To Single");
                        for(int i_cat = 0; i_cat < INT_CAT; i_cat++) begin
                            $display("               %-10s = %d", 
                                int_category_o[i_cat], int_cov_array_i[itype][mode][i_cat]);
                        end
                    end
                end

                $display("\n   INTEGER_o");
                for (int itype = 0; itype < 2; itype++) begin
                    $display("       %s", itype ? "UINT" : "INT");
                    for(int category = 0; category < FP_OPCAT_O; category++) begin
                        $display("           %-16s = %d", 
                            fp_category_o[category], int_cov_array_o[itype][category]);
                    end
                end
                
                $display("\n   FLOATING POINT_i");
                for (int isDouble = 0; isDouble < FP_TYPE; isDouble++) begin
                    $display("       %s", fp_datatype[isDouble]);
                    for (int mode = 0; mode < FP_OP; mode++) begin
                            $display("           %s", op_mode_category[mode]);
                        for(int round = 0; round < FP_RM; round++) begin
                                $display("               %s", fp_roundmode[round]);
                            for(int category = 0; category < FP_OPCAT_I; category++)begin
                                $display("                   %s", fp_category_i[category]);
                                for(int sign = 0; sign < FP_SIGNS; sign++) begin
                                    $display("                       %-10s = %d", 
                                        sign ? "NEGATIVE" : "POSITIVE", fp_cov_array_i[isDouble][mode][round][category][sign]);
                                end
                            end
                        end
                    end
                end

                $display("\n   FLOATING POINT_o");
                for (int isDouble = 0; isDouble < FP_TYPE; isDouble++) begin
                    $display("       %s", fp_datatype[isDouble]);
                    for (int mode = 0; mode < FP_OP; mode++) begin
                            $display("           %s", op_mode_category[mode]);
                        for(int round = 0; round < FP_RM; round++) begin
                                $display("               %s", fp_roundmode[round]);
                            for(int category = 0; category < FP_OPCAT_O; category++)begin
                                $display("                   %-24s = %d",
                                    fp_category_o[category], fp_cov_array_o[isDouble][mode][round][category]);
                            end
                        end
                    end
                end
            end

        endfunction

        function automatic bit isCovered(int min_cover = MIN_COVER, covergroup_t whichCovGroup = ALL);
            
            foreach(int_cov_array_i[itype, mode, category]) begin
                int_covered_count_i += int_cov_array_i[itype][mode][category] >= min_cover;
                int_total_count_i += 1;
            end
            
            foreach(int_cov_array_o[itype, category]) begin
                int_covered_count_o += int_cov_array_o[itype][category] >= min_cover;
                int_total_count_o += 1;
            end

            foreach(fp_cov_array_i[isDouble, mode, round, category, sign]) begin
                fpd_covered_count_i +=  isDouble && (fp_cov_array_i[isDouble][mode][round][category][sign] >= min_cover);
                fps_covered_count_i += !isDouble && (fp_cov_array_i[isDouble][mode][round][category][sign] >= min_cover);
                fp_total_count_i += 1;
            end
            foreach(fp_cov_array_o[isDouble, mode, round, category]) begin
                fpd_covered_count_o +=  isDouble && fp_cov_array_o[isDouble][mode][round][category] >= min_cover;
                fps_covered_count_o += !isDouble && fp_cov_array_o[isDouble][mode][round][category] >= min_cover;
                fp_total_count_o += 1;
            end

            int_cov_percent = ( real'(int_covered_count_i + int_covered_count_o) / 
                                real'(int_total_count_i + int_total_count_o) ) * 100;
            fps_cov_percent = ( real'(fps_covered_count_i + fps_covered_count_o) / 
                                real'((fp_total_count_i + fp_total_count_o)/2)) * 100;
            fpd_cov_percent = ( real'(fpd_covered_count_i + fpd_covered_count_o) / 
                                real'((fp_total_count_i + fp_total_count_o)/2)) * 100;

            case (whichCovGroup)
                ALL: begin
                    return  (int_covered_count_i == int_total_count_i) &&
                            (int_covered_count_o == int_total_count_o) &&
                            (fps_covered_count_i == (fp_total_count_i/2)) &&
                            (fps_covered_count_o == (fp_total_count_o/2)) &&
                            (fpd_covered_count_i == (fp_total_count_i/2)) &&
                            (fpd_covered_count_o == (fp_total_count_o/2));
                end 
                INT: begin
                    return  (int_covered_count_i == int_total_count_i) &&
                            (int_covered_count_o == int_total_count_o);
                end
                SINGLE: begin
                    return  (fps_covered_count_i == (fp_total_count_i/2)) &&
                            (fps_covered_count_o == (fp_total_count_o/2));
                end
                DOUBLE: begin
                    return  (fpd_covered_count_i == (fp_total_count_i/2)) &&
                            (fpd_covered_count_o == (fp_total_count_o/2));
                end
            endcase

        endfunction

        function automatic int WhichIntCategory_i();
            bit [2:0] categoryB = {int_norm_b, int_zero_b, int_corner_b}; 
            case (categoryB)
                3'b100: return 0; 
                3'b010: return 1; 
                3'b001: return 2; 
                3'b011: return 2; 
                default:    return 3;
            endcase
        endfunction

        function automatic int WhichFPOpMode();
            case (ctrl)
                4, 7: return 0;
                5, 8: return 1;
                6, 9: return 2;
                default: return 3;
            endcase
        endfunction

    endclass //className

endpackage
