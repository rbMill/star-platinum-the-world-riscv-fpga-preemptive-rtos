import typedefs::*;
import new_cover_pkg::*;
import param::MIN_COVER;

package uni_divsqrt_cov_pkg;
    
    class uni_divsqrt_cov extends new_cover_class;

        localparam INT_OP       = 4;
        localparam INT_OPCAT_AB = 9;
        localparam INT_OPCAT_O  = 3;
        localparam INT_SIGNS    = 4;
        localparam FP_TYPE      = 2;
        localparam FP_OP        = 2;
        localparam FP_RM        = 5;
        localparam FP_OPCAT_A   = 7;
        localparam FP_OPCAT_B   = 7;
        localparam FP_OPCAT_O   = 10;
        localparam FP_SIGNS     = 4;

        int int_cov_array_i[INT_OP][INT_OPCAT_AB][INT_SIGNS];
        int int_cov_array_o[INT_OP][INT_OPCAT_O];
        int fp_cov_array_i[FP_TYPE][FP_OP][FP_RM][FP_OPCAT_A][FP_OPCAT_B][FP_SIGNS];
        int fp_cov_array_o[FP_TYPE][FP_OP][FP_RM][FP_OPCAT_O];

        bit fp_dividebyzero;

        string int_opmode_category[] = '{
            "INT32_DIV",
            "INT32_REM"
        };
        string fp_opmode_category[] = '{
            "FP_DIV",
            "FP_SQRT"
        };

        string fp_category_o[] = '{ 
            "FP_NORMAL",
            "FP_ZERO",
            "FP_SUBNORMAL",
            "FP_CORNER_CASE",
            "FP_CNAN",
            "FP_OVERFLOW",
            "FP_UNDERFLOW",
            "FP_INEXACT",
            "FP_DIVIDE_BY_ZERO",
            "FP_INVALID",
            "INVALID CATEGORY"
        };

        constraint int_div {
            ctrl == 0;
        }
        constraint int_rem {
            ctrl == 1;
        }
        constraint uint_div {
            ctrl == 2;
        }
        constraint uint_rem {
            ctrl == 3;
        }
        constraint fp32_div {
            ctrl == 4;
        }
        constraint fp32_sqrt {
            ctrl == 5;
        }
        constraint fp64_div {
            ctrl == 6;
        }
        constraint fp64_sqrt {
            ctrl == 7;
        }
        constraint int_only {
            ctrl inside {[0:3]};
        }
        constraint s_only {
            ctrl inside {4,5};
        }
        constraint d_only {
            ctrl inside {6,7};
        }
        constraint all {
            ctrl inside {[0:7]}; 
        }

        function new();
            super.new();
            foreach(int_cov_array_i[mode, category, sign]) begin
                int_cov_array_i[mode][category][sign] = 0;
                int_cov_array_i[mode][1][2'b01] = MIN_COVER;
                int_cov_array_i[mode][1][2'b11] = MIN_COVER;
                int_cov_array_i[mode][3][2'b10] = MIN_COVER;
                int_cov_array_i[mode][3][2'b11] = MIN_COVER;
                int_cov_array_i[mode][4][2'b01] = MIN_COVER;
                int_cov_array_i[mode][4][2'b10] = MIN_COVER;
                int_cov_array_i[mode][4][2'b11] = MIN_COVER;
                int_cov_array_i[mode][5][2'b10] = MIN_COVER;
                int_cov_array_i[mode][5][2'b11] = MIN_COVER;
                int_cov_array_i[mode][7][2'b01] = MIN_COVER;
                int_cov_array_i[mode][7][2'b11] = MIN_COVER;
            end
            
            foreach(int_cov_array_o[mode, category]) begin
                int_cov_array_o[mode][category] = 0;
            end
            foreach(fp_cov_array_i[isDouble, mode, round, categoryA, categoryB, sign]) begin
                fp_cov_array_i[isDouble][mode][round][categoryA][categoryB][sign] = 0;
            end
            foreach(fp_cov_array_o[isDouble, mode, round, category]) begin
                fp_cov_array_o[isDouble][mode][round][category] = 0;
            end
        endfunction

        function void post_randomize();
            if (ctrl inside {6,7}) begin
                fp_manual_randomize(ctrl inside {6,7});
                fpd_counter += 1; 
            end
            else if (ctrl inside {4,5}) begin
                fp_manual_randomize(ctrl inside {6,7});
                fps_counter += 1; 
            end
            else begin
                int_counter += 1; 
                int_manual_randomize();
            end
        endfunction

        function void sample(bit [63:0] dut_out, bit [4:0] flags);
            op_mode     = ctrl inside {1, 5, 7};
            isDouble    = ctrl inside {6, 7};
            categorize(dut_out, flags);

            if(ctrl inside {0, 1}) begin
                int_cat_i    = WhichIntCategory_i();
                int_cat_o    = WhichIntCategory_o();
                int_sign_cat = WhichIntSignCategory(intA, intB);
                int_cov_array_i[op_mode][int_cat_i][int_sign_cat]++;
                int_cov_array_o[op_mode][int_cat_o]++;
            end
            else begin
                fp_cat_a     = WhichFPCategory_i(isDouble, 1); 
                fp_cat_b     = WhichFPCategory_i(isDouble, 0); 
                fp_cat_o     = WhichFPCategory_o(isDouble); 
                fp_sign_cat  = WhichFPSignCategory(op_a, op_b); 
                fp_cov_array_i[isDouble][op_mode][rm][fp_cat_a][fp_cat_b][fp_sign_cat]++;
                fp_cov_array_o[isDouble][op_mode][rm][fp_cat_o]++;
                fp_cov_array_o[isDouble][op_mode][rm][5] += fp_overflow;
                fp_cov_array_o[isDouble][op_mode][rm][6] += fp_underflow;
                fp_cov_array_o[isDouble][op_mode][rm][7] += fp_inexact;
                fp_cov_array_o[isDouble][op_mode][rm][8] += fp_dividebyzero;
                fp_cov_array_o[isDouble][op_mode][rm][9] += fp_invalid;
            end

        endfunction

        function void categorize(bit [63:0] dut_out, bit [4:0] flags);
            
            if (ctrl inside {0, 1}) begin
                int_norm_a      = IsIntNormal(intA);
                int_norm_b      = IsIntNormal(intB);
                int_zero_a      = intA == 0;
                int_zero_b      = intB == 0;
                int_corner_a    = IsIntCornerCase(intA);
                int_corner_b    = IsIntCornerCase(intB);
                int_normal_o    = IsIntNormal(dut_out[31:0]);
                int_zero_o      = dut_out[31:0] == 0;
                int_corner_o    = IsIntCornerCase(dut_out[31:0]);
            end
            else if (ctrl inside {4, 5}) begin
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
                fp_norm_o       = IsSingleNormal(dut_out);
                fp_subnorm_o    = IsSingleSubnormal(dut_out);
                fp_zero_o       = IsSingleZero(dut_out);
                fp_s_corner_o   = IsSingleCornerCase(dut_out);
                fp_s_cnan_o     = IsSingleCNAN(dut_out);
                fp_invalid      = flags[4];
                fp_dividebyzero = flags[3];
                fp_overflow     = flags[2];
                fp_underflow    = flags[1];
                fp_inexact      = flags[0];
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
                fp_norm_o       = IsDoubleNormal(dut_out);
                fp_subnorm_o    = IsDoubleSubnormal(dut_out);
                fp_zero_o       = IsDoubleZero(dut_out);
                fp_d_corner_o   = IsDoubleCornerCase(dut_out);
                fp_d_cnan_o     = IsDoubleCNAN(dut_out);
                fp_invalid      = flags[4];
                fp_dividebyzero = flags[3];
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
                for (int mode = 0; mode < INT_OP; mode++) begin
                    $display("       %s", int_opmode_category[mode]);
                    for(int category = 0; category < INT_OPCAT_AB; category++) begin
                        $display("           %s", int_category_i[category]);
                        for(int sign = 0; sign < INT_SIGNS; sign++) begin
                            $display("               %-10s = %d", 
                                sign_category[sign], int_cov_array_i[mode][category][sign]);
                        end
                    end
                end

                $display("\n   INTEGER_o");
                for (int mode = 0; mode < INT_OP; mode++) begin
                    $display("       %s", int_opmode_category[mode]);
                    for(int category = 0; category < INT_OPCAT_O; category++) begin
                        $display("           %-16s = %d", 
                            int_category_o[category], int_cov_array_o[mode][category]);
                    end
                end
                
                $display("\n   FLOATING POINT_i");
                for (int isDouble = 0; isDouble < FP_TYPE; isDouble++) begin
                    $display("       %s", fp_datatype[isDouble]);
                    for (int mode = 0; mode < FP_OP; mode++) begin
                            $display("           %s", fp_opmode_category[mode]);
                        for(int round = 0; round < FP_RM; round++) begin
                                $display("               %s", fp_roundmode[round]);
                            for(int categoryA = 0; categoryA < FP_OPCAT_A; categoryA++)begin
                                for(int categoryB = 0; categoryB < FP_OPCAT_B; categoryB++)begin
                                    $display("                   %s", {fp_category_i[categoryA], " x ", fp_category_i[categoryB]});
                                    for(int sign = 0; sign < FP_SIGNS; sign++) begin
                                        $display("                       %-10s = %d", 
                                            sign_category[sign], fp_cov_array_i[isDouble][mode][round][categoryA][categoryB][sign]);
                                    end
                                end
                            end
                        end
                    end
                end

                $display("\n   FLOATING POINT_o");
                for (int isDouble = 0; isDouble < FP_TYPE; isDouble++) begin
                    $display("       %s", fp_datatype[isDouble]);
                    for (int mode = 0; mode < FP_OP; mode++) begin
                            $display("           %s", fp_opmode_category[mode]);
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

        typedef enum int { 
            INTDIV_NORMxNORM,
            INTDIV_NORMxZERO,
            INTDIV_NORMxCORNER,
            INTDIV_ZEROxNORM,
            INTDIV_ZEROxZERO,
            INTDIV_ZEROxCORNER,
            INTDIV_CORNERxNORM,
            INTDIV_CORNERxZERO,
            INTDIV_CORNERxCORNER,
            INTDIV_EQUAL,
            INTDIV_MAGEQUAL,
            INTDIV_LOW_DIVISOR1,
            INTDIV_LOW_DIVISOR2,
            INTDIV_LOW_DIVISOR3,
            INTDIV_LOW_DIVISOR4,
            INTDIV_LOW_DIVISOR5,
            INTDIV_LOW_OPERANDS1,
            INTDIV_LOW_OPERANDS2,
            INTDIV_LOW_OPERANDS3,
            INTDIV_LOW_OPERANDS4,
            INTDIV_LOW_OPERANDS5
        } intdiv_coverpoint_t;

        intdiv_coverpoint_t intdiv_covpoint = INTDIV_NORMxNORM;

        function void int_manual_randomize(int int_divisor = 21, intdiv_coverpoint_t whichCoverpoint = intdiv_covpoint);

            int_counter_div = TESTNUM / int_divisor;

            signA = $urandom;
            signB = $urandom;

            case (whichCoverpoint)
                INTDIV_NORMxNORM: begin
                    intA = $random;
                    intA = (intA inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intA;  

                    intB = $random;
                    intB = (intB inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intB;  
                end 
                INTDIV_NORMxZERO: begin
                    intA = $random;
                    intA = (intA inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intA;  

                    intB = 0;
                end
                INTDIV_NORMxCORNER: begin
                    intA = $random;
                    intA = (intA inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intA;  
                
                    intB = signB ? SV_INT32_MIN : SV_INT32_MAX;
                end
                INTDIV_ZEROxNORM: begin
                    intA = 0;

                    intB = $random;
                    intB = (intB inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intB;  
                end
                INTDIV_ZEROxZERO: begin
                    intA = 0;
                    intB = 0;
                end
                INTDIV_ZEROxCORNER: begin  
                    intA = 0;
                    intB = signB ? SV_INT32_MIN : SV_INT32_MAX;
                end
                INTDIV_CORNERxNORM: begin
                    intA = signA ? SV_INT32_MIN : SV_INT32_MAX;

                    intB = $random;
                    intB = (intB inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intB;  
                end
                INTDIV_CORNERxZERO: begin
                    intA = signA ? SV_INT32_MIN : SV_INT32_MAX;
                    intB = 0;
                end
                INTDIV_CORNERxCORNER: begin
                    intA = signA ? SV_INT32_MIN : SV_INT32_MAX;
                    intB = signB ? SV_INT32_MIN : SV_INT32_MAX;
                end
                INTDIV_EQUAL: begin
                    intA = $random;
                    intB = intA;
                end
                INTDIV_MAGEQUAL: begin
                    intA = $urandom;
                    intB = intA;
                end 
                INTDIV_LOW_DIVISOR1: begin
                    intA = $urandom;
                    intB = 2'($urandom);
                end 
                INTDIV_LOW_DIVISOR2: begin
                    intA = $urandom;
                    intB = 4'($urandom);
                end 
                INTDIV_LOW_DIVISOR3: begin
                    intA = $urandom;
                    intB = 8'($urandom);
                end 
                INTDIV_LOW_DIVISOR4: begin
                    intA = $urandom;
                    intB = 16'($urandom);
                end 
                INTDIV_LOW_DIVISOR5: begin
                    intA = $urandom;
                    intB = 25'($urandom);
                end 
                INTDIV_LOW_OPERANDS1: begin
                    intA = 2'($urandom);
                    intB = 2'($urandom);
                end 
                INTDIV_LOW_OPERANDS2: begin
                    intA = 4'($urandom);
                    intB = 4'($urandom);
                end 
                INTDIV_LOW_OPERANDS3: begin
                    intA = 8'($urandom);
                    intB = 8'($urandom);
                end 
                INTDIV_LOW_OPERANDS4: begin
                    intA = 16'($urandom);
                    intB = 16'($urandom);
                end 
                INTDIV_LOW_OPERANDS5: begin
                    intA = 25'($urandom);
                    intB = 25'($urandom);
                end 
            endcase
            
            op_a = {32'd0, intA};
            op_b = {32'd0, intB};

            if (int_counter % int_counter_div == (int_counter_div - 1)) begin
                $display("IntDivCovPoint %d", intdiv_covpoint);
                intdiv_covpoint = intdiv_covpoint.next();
            end 

        endfunction

        function automatic bit isCovered(int min_cover = MIN_COVER, covergroup_t whichCovGroup = ALL);
            
            foreach(int_cov_array_i[mode, category, sign]) begin
                int_covered_count_i += int_cov_array_i[mode][category][sign] >= min_cover;
                int_total_count_i += 1;
            end
            
            foreach(int_cov_array_o[mode, category]) begin
                int_covered_count_o += int_cov_array_o[mode][category] >= min_cover;
                int_total_count_o += 1;
            end

            foreach(fp_cov_array_i[isDouble, mode, round, categoryA, categoryB, sign]) begin
                fpd_covered_count_i +=  isDouble && (fp_cov_array_i[isDouble][mode][round][categoryA][categoryB][sign] >= min_cover);
                fps_covered_count_i += !isDouble && (fp_cov_array_i[isDouble][mode][round][categoryA][categoryB][sign] >= min_cover);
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

    endclass //className

endpackage
