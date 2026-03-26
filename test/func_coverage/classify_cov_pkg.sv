package classify_cov_pkg;
    
    import typedefs::*;
    import new_cover_pkg::*;
    import param::MIN_COVER;

    class classify_cov extends new_cover_class;

        localparam FP_TYPE      = 2;    // Single and Double
        localparam FP_OP        = 1;    // Classify
        localparam FP_RM        = 5;
        localparam FP_OPCAT_I   = 7;
        localparam FP_SIGNS     = 2;

        localparam FP_DIV   = 9;

        int fp_cov_array_i[FP_TYPE][FP_OP][FP_RM][FP_OPCAT_I][FP_SIGNS];

        /*
            0 - 11_100 -> Single Classify
            1 - 11_101 -> Double Classify
        */

        // String Arrays for each Category
        string op_mode_category[] = '{
            "Single Classify",
            "Double Classify"        
        };

        constraint s_only {
            ctrl == 0;
        }
        constraint d_only {
            ctrl == 1;
        }
        constraint all {
            ctrl inside {[0:1]}; 
        }

        function new();
            super.new();
            foreach(fp_cov_array_i[isDouble, mode, round, category, sign]) begin
                fp_cov_array_i[isDouble][mode][round][category][sign] = 0;
            end
        endfunction

        function void post_randomize();
            if (ctrl == 1) begin
                fp_manual_randomize(ctrl == 1, FP_DIV);
                fpd_counter += 1; 
            end
            else begin
                fp_manual_randomize(ctrl == 1, FP_DIV);
                fps_counter += 1; 
            end
        endfunction

        function void sample(bit [63:0] dut_out, bit [3:0] flags);

            categorize(dut_out, flags);

            isDouble     = ctrl;
            op_mode      = 0;
            fp_cat_b     = WhichFPCategory_i(isDouble, 0);
            fp_sign_cat  = op_b[63];
            fp_cov_array_i[isDouble][op_mode][rm][fp_cat_b][fp_sign_cat]++;

        endfunction

        function void categorize(bit [63:0] dut_out, bit [3:0] flags);
            
            if (ctrl == 0) begin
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
            
        endfunction

        function void print_cover(int min_cover = MIN_COVER, bit displayCovPoints = 0);

            void'(isCovered(min_cover));
            $display("\n*************************************");
            $display("****                             ****");
            $display("****       COVERAGE RESULT       ****");
            $display("****                             ****");
            $display("*************************************");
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

            end

        endfunction

        function automatic bit isCovered(int min_cover = MIN_COVER, covergroup_t whichCovGroup = ALL);
            
            foreach(fp_cov_array_i[isDouble, mode, round, category, sign]) begin
                fpd_covered_count_i +=  isDouble && (fp_cov_array_i[isDouble][mode][round][category][sign] >= min_cover);
                fps_covered_count_i += !isDouble && (fp_cov_array_i[isDouble][mode][round][category][sign] >= min_cover);
                fp_total_count_i += 1;
            end

            fps_cov_percent = ( real'(fps_covered_count_i + fps_covered_count_o) / 
                                real'((fp_total_count_i + fp_total_count_o)/2)) * 100;
            fpd_cov_percent = ( real'(fpd_covered_count_i + fpd_covered_count_o) / 
                                real'((fp_total_count_i + fp_total_count_o)/2)) * 100;

            case (whichCovGroup)
                ALL: begin
                    return  (fps_covered_count_i == (fp_total_count_i/2)) &&
                            (fps_covered_count_o == (fp_total_count_o/2)) &&
                            (fpd_covered_count_i == (fp_total_count_i/2)) &&
                            (fpd_covered_count_o == (fp_total_count_o/2));
                end 
                SINGLE: begin
                    return  (fps_covered_count_i == (fp_total_count_i/2)) &&
                            (fps_covered_count_o == (fp_total_count_o/2));
                end
                default: begin
                    return  (fpd_covered_count_i == (fp_total_count_i/2)) &&
                            (fpd_covered_count_o == (fp_total_count_o/2));
                end
            endcase

        endfunction

    endclass //className

endpackage
