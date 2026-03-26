import typedefs::*;
import new_cover_pkg::*;
import param::MIN_COVER;

package sign_inj_cov_pkg;
    
    class sign_inj_cov extends new_cover_class;

        rand bit [4:0] ctrl;

        /*
            0 - 00_101 -> Single Sign Injection
            1 - 00_110 -> Single Sign Neg Injection
            2 - 00_111 -> Single Sign XOR Injection
            3 - 01_101 -> Double Sign Injection
            4 - 01_110 -> Double Sign Neg Injection
            5 - 01_111 -> Double Sign XOR Injection
        */


        string op_mode_category[] = '{"SIGN INJECTION", "SIGN NEG INJECTION", "SIGN XOR INJECTION"};

        localparam FP_TYPE      = 2;
        localparam FP_OP        = 3;
        localparam FP_OPCAT_A   = 7;
        localparam FP_OPCAT_B   = 7;
        localparam FP_OPCAT_O   = 2;
        localparam FP_SIGNS     = 4;

        int fp_cov_array_i[FP_TYPE][FP_OP][FP_OPCAT_A][FP_OPCAT_B][FP_SIGNS];
        int fp_cov_array_o[FP_TYPE][FP_OP][FP_OPCAT_O];

        constraint s_only {
            ctrl inside {[0:2]};
        }
        constraint d_only {
            ctrl inside {[3:5]};
        }
        constraint all {
            ctrl inside {[0:5]}; 
        }

        function new();
            super.new();
            foreach(fp_cov_array_i[isDouble, mode, categoryA, categoryB, sign]) begin
                fp_cov_array_i[isDouble][mode][categoryA][categoryB][sign] = 0;
            end
            foreach(fp_cov_array_o[isDouble, mode, category]) begin
                fp_cov_array_o[isDouble][mode][category] = 0;
            end
        endfunction

        function void post_randomize();
            if (ctrl inside {[3:5]}) begin
                fp_manual_randomize(ctrl inside {[3:5]});
                fpd_counter += 1; 
            end
            else begin
                fp_manual_randomize(ctrl inside {[3:5]});
                fps_counter += 1; 
            end
        endfunction

        function void sample(bit [63:0] dut_out, bit nv_flag);
            op_mode     = ctrl;
            isDouble    = ctrl inside {[3:5]};
            categorize(dut_out, nv_flag);

            fp_cat_a     = WhichFPCategory_i(isDouble, 1); 
            fp_cat_b     = WhichFPCategory_i(isDouble, 0); 
            fp_cat_o     = fp_invalid; 
            fp_sign_cat  = WhichFPSignCategory(op_a, op_b); 
            fp_cov_array_i[isDouble][op_mode][fp_cat_a][fp_cat_b][fp_sign_cat]++;
            fp_cov_array_o[isDouble][op_mode][fp_cat_o]++;

        endfunction

        function void categorize(bit [63:0] dut_out, bit nv_flag);
            
            if (ctrl inside {[0:2]}) begin
                fp_norm_a       = IsSingleNormal(op_a);
                fp_norm_b       = IsSingleNormal(op_b);
                fp_subnorm_a    = IsSingleSubnormal(op_a);
                fp_subnorm_b    = IsSingleSubnormal(op_b);
                fp_zero_a       = IsSingleZero(op_a);
                fp_zero_b       = IsSingleZero(op_b);
                fp_s_corner_a   = IsSingleCornerCase(op_a);
                fp_s_corner_b   = IsSingleCornerCase(op_b);
                fp_s_qnan_a     = IsSingleQNAN(op_a);
                fp_s_qnan_b     = IsSingleQNAN(op_b);
                fp_s_snan_a     = IsSingleSNAN(op_a);
                fp_s_snan_b     = IsSingleSNAN(op_b);
                fp_s_inf_a      = IsSingleInf(op_a);
                fp_s_inf_b      = IsSingleInf(op_b);
                fp_invalid      = nv_flag;
            end
            else begin
                fp_norm_a       = IsDoubleNormal(op_a);
                fp_norm_b       = IsDoubleNormal(op_b);
                fp_subnorm_a    = IsDoubleSubnormal(op_a);
                fp_subnorm_b    = IsDoubleSubnormal(op_b);
                fp_zero_a       = IsDoubleZero(op_a);
                fp_zero_b       = IsDoubleZero(op_b);
                fp_d_corner_a   = IsDoubleCornerCase(op_a);
                fp_d_corner_b   = IsDoubleCornerCase(op_b);
                fp_d_qnan_a     = IsDoubleQNAN(op_a);
                fp_d_qnan_b     = IsDoubleQNAN(op_b);
                fp_d_snan_a     = IsDoubleSNAN(op_a);
                fp_d_snan_b     = IsDoubleSNAN(op_b);
                fp_d_inf_a      = IsDoubleInf(op_a);
                fp_d_inf_b      = IsDoubleInf(op_b);
                fp_invalid      = nv_flag;               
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
                        for(int categoryA = 0; categoryA < FP_OPCAT_A; categoryA++)begin
                            for(int categoryB = 0; categoryB < FP_OPCAT_B; categoryB++)begin
                                $display("              %s", {fp_category_i[categoryA], " x ", fp_category_i[categoryB]});
                                for(int sign = 0; sign < 4; sign++) begin
                                    $display("                  %-10s = %d", 
                                        sign_category[sign], fp_cov_array_i[isDouble][mode][categoryA][categoryB][sign]);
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
                        for(int category = 0; category < FP_OPCAT_O; category++)begin
                            $display("              %-8s = %d",
                                (category ? "NV_HIGH" : "NV_LOW"), fp_cov_array_o[isDouble][mode][category]);
                        end
                    end
                end
            end

        endfunction

        function automatic bit isCovered(int min_cover = MIN_COVER, covergroup_t whichCovGroup = ALL);
            
            foreach(fp_cov_array_i[isDouble, mode, categoryA, categoryB, sign]) begin
                fpd_covered_count_i +=  isDouble && (fp_cov_array_i[isDouble][mode][categoryA][categoryB][sign] >= min_cover);
                fps_covered_count_i += !isDouble && (fp_cov_array_i[isDouble][mode][categoryA][categoryB][sign] >= min_cover);
                fp_total_count_i += 1;
            end
            foreach(fp_cov_array_o[isDouble, mode, category]) begin
                fpd_covered_count_o +=  isDouble && fp_cov_array_o[isDouble][mode][category] >= min_cover;
                fps_covered_count_o += !isDouble && fp_cov_array_o[isDouble][mode][category] >= min_cover;
                fp_total_count_o += 1;
            end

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
