`ifdef VERILATOR
    `include "test/base_class/cover_pkg.sv"
    `include "include/param.sv"
    `include "include/typedefs.sv"
`endif 

import typedefs::*;
import cover_pkg::*;
import param::MIN_COVER;

package uni_mul_cov_pkg;
    
    class uni_mul_cov extends cover_class;

        int int_cov_array_i[4][9][4];
        int int_cov_array_o[4][3];
        int fp_cov_array_i[2][2][5][16][4];
        int fp_cov_array_o[2][2][5][7];

        constraint int_only {
            ctrl inside {0,1,2,3};
        }
        constraint s_only {
            ctrl inside {4};
        }
        constraint d_only {
            ctrl inside {6};
        }
        constraint all {
            !(ctrl inside {5, 7}); 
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
            foreach(fp_cov_array_i[isDouble, mode, round, category, sign]) begin
                fp_cov_array_i[isDouble][mode][round][category][sign] = 0;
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

        function void sample(bit [63:0] dut_out, bit [2:0] flags);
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
                fp_cat_i     = WhichFPCategory_i(isDouble); 
                fp_cat_o     = WhichFPCategory_o(isDouble); 
                fp_sign_cat  = WhichFPSignCategory(op_a, op_b); 
                fp_cov_array_i[isDouble][op_mode][rm][fp_cat_i][fp_sign_cat]++;
                fp_cov_array_o[isDouble][op_mode][rm][fp_cat_o]++;
                fp_cov_array_o[isDouble][op_mode][rm][4] += flags[2];
                fp_cov_array_o[isDouble][op_mode][rm][5] += flags[1];
                fp_cov_array_o[isDouble][op_mode][rm][6] += flags[0];
            end

        endfunction

        function void categorize(bit [63:0] dut_out, bit [2:0] flags);
            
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
                fp_norm_o       = IsSingleNormal(dut_out);
                fp_subnorm_o    = IsSingleSubnormal(dut_out);
                fp_zero_o       = IsSingleZero(dut_out);
                fp_s_corner_o   = IsSingleCornerCase(dut_out);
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
                fp_norm_o       = IsDoubleNormal(dut_out);
                fp_subnorm_o    = IsDoubleSubnormal(dut_out);
                fp_zero_o       = IsDoubleZero(dut_out);
                fp_d_corner_o   = IsDoubleCornerCase(dut_out);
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
                for (int mode = 0; mode < 2; mode++) begin
                    $display("       %s", op_mode_category[mode]);
                    for(int category = 0; category < 9; category++) begin
                        $display("           %s", int_category_i[category]);
                        for(int sign = 0; sign < 4; sign++) begin
                            $display("               %-10s = %d", 
                                sign_category[sign], int_cov_array_i[mode][category][sign]);
                        end
                    end
                end

                $display("\n   INTEGER_o");
                for (int mode = 0; mode < 2; mode++) begin
                    $display("       %s", op_mode_category[mode]);
                    for(int category = 0; category < 3; category++) begin
                        $display("           %-16s = %d", 
                            int_category_o[category], int_cov_array_o[mode][category]);
                    end
                end
                
                $display("\n   FLOATING POINT_i");
                for (int isDouble = 0; isDouble < 2; isDouble++) begin
                    $display("       %s", fp_datatype[isDouble]);
                    for (int mode = 0; mode < 2; mode++) begin
                            $display("           %s", op_mode_category[mode]);
                        for(int round = 0; round < 5; round++) begin
                                $display("               %s", fp_roundmode[round]);
                            for(int category = 0; category < 16; category++)begin
                                $display("                   %s", fp_category_i[category]);
                                for(int sign = 0; sign < 4; sign++) begin
                                    $display("                       %-10s = %d", 
                                        sign_category[sign], fp_cov_array_i[isDouble][mode][round][category][sign]);
                                end
                            end
                        end
                    end
                end

                $display("\n   FLOATING POINT_o");
                for (int isDouble = 0; isDouble < 2; isDouble++) begin
                    $display("       %s", fp_datatype[isDouble]);
                    for (int mode = 0; mode < 2; mode++) begin
                            $display("           %s", op_mode_category[mode]);
                        for(int round = 0; round < 5; round++) begin
                                $display("               %s", fp_roundmode[round]);
                            for(int category = 0; category < 7; category++)begin
                                $display("                   %-24s = %d",
                                    fp_category_o[category], fp_cov_array_o[isDouble][mode][round][category]);
                            end
                        end
                    end
                end
            end

        endfunction

        function automatic bit isCovered(int min_cover = MIN_COVER, covergroup_t whichCovGroup = ALL);
            
            foreach(int_cov_array_i[mode, category, sign]) begin
                int_covered_count_i += int_cov_array_i[mode][category][sign] >= min_cover;
                int_total_count_i += 1;
            end
            `ifdef VERILATOR
    `include "test/base_class/cover_pkg.sv"
    `include "include/param.sv"
    `include "include/typedefs.sv"
`endif 

import typedefs::*;
import cover_pkg::*;
import param::MIN_COVER;

package uni_addsub_cov_pkg;
    
    class uni_addsub_cov extends cover_class;

        int int_cov_array_i[2][9][4];
        int int_cov_array_o[2][3];
        int fp_cov_array_i[2][2][5][16][4];
        int fp_cov_array_o[2][2][5][7];

        constraint int_only {
            ctrl inside {0,1};
        }
        constraint s_only {
            ctrl inside {4,5};
        }
        constraint d_only {
            ctrl inside {6,7};
        }
        constraint all {
            !(ctrl inside {2, 3}); 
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
            foreach(fp_cov_array_i[isDouble, mode, round, category, sign]) begin
                fp_cov_array_i[isDouble][mode][round][category][sign] = 0;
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

        function void sample(bit [63:0] dut_out, bit [2:0] flags);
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
                fp_cat_i     = WhichFPCategory_i(isDouble); 
                fp_cat_o     = WhichFPCategory_o(isDouble); 
                fp_sign_cat  = WhichFPSignCategory(op_a, op_b); 
                fp_cov_array_i[isDouble][op_mode][rm][fp_cat_i][fp_sign_cat]++;
                fp_cov_array_o[isDouble][op_mode][rm][fp_cat_o]++;
                fp_cov_array_o[isDouble][op_mode][rm][4] += flags[2];
                fp_cov_array_o[isDouble][op_mode][rm][5] += flags[1];
                fp_cov_array_o[isDouble][op_mode][rm][6] += flags[0];
            end

        endfunction

        function void categorize(bit [63:0] dut_out, bit [2:0] flags);
            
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
                fp_norm_o       = IsSingleNormal(dut_out);
                fp_subnorm_o    = IsSingleSubnormal(dut_out);
                fp_zero_o       = IsSingleZero(dut_out);
                fp_s_corner_o   = IsSingleCornerCase(dut_out);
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
                fp_norm_o       = IsDoubleNormal(dut_out);
                fp_subnorm_o    = IsDoubleSubnormal(dut_out);
                fp_zero_o       = IsDoubleZero(dut_out);
                fp_d_corner_o   = IsDoubleCornerCase(dut_out);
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
                for (int mode = 0; mode < 2; mode++) begin
                    $display("       %s", op_mode_category[mode]);
                    for(int category = 0; category < 9; category++) begin
                        $display("           %s", int_category_i[category]);
                        for(int sign = 0; sign < 4; sign++) begin
                            $display("               %-10s = %d", 
                                sign_category[sign], int_cov_array_i[mode][category][sign]);
                        end
                    end
                end

                $display("\n   INTEGER_o");
                for (int mode = 0; mode < 2; mode++) begin
                    $display("       %s", op_mode_category[mode]);
                    for(int category = 0; category < 3; category++) begin
                        $display("           %-16s = %d", 
                            int_category_o[category], int_cov_array_o[mode][category]);
                    end
                end
                
                $display("\n   FLOATING POINT_i");
                for (int isDouble = 0; isDouble < 2; isDouble++) begin
                    $display("       %s", fp_datatype[isDouble]);
                    for (int mode = 0; mode < 2; mode++) begin
                            $display("           %s", op_mode_category[mode]);
                        for(int round = 0; round < 5; round++) begin
                                $display("               %s", fp_roundmode[round]);
                            for(int category = 0; category < 16; category++)begin
                                $display("                   %s", fp_category_i[category]);
                                for(int sign = 0; sign < 4; sign++) begin
                                    $display("                       %-10s = %d", 
                                        sign_category[sign], fp_cov_array_i[isDouble][mode][round][category][sign]);
                                end
                            end
                        end
                    end
                end

                $display("\n   FLOATING POINT_o");
                for (int isDouble = 0; isDouble < 2; isDouble++) begin
                    $display("       %s", fp_datatype[isDouble]);
                    for (int mode = 0; mode < 2; mode++) begin
                            $display("           %s", op_mode_category[mode]);
                        for(int round = 0; round < 5; round++) begin
                                $display("               %s", fp_roundmode[round]);
                            for(int category = 0; category < 7; category++)begin
                                $display("                   %-24s = %d",
                                    fp_category_o[category], fp_cov_array_o[isDouble][mode][round][category]);
                            end
                        end
                    end
                end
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

    endclass //className

endpackage

            foreach(int_cov_array_o[mode, category]) begin
                int_covered_count_o += int_cov_array_o[mode][category] >= min_cover;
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

    endclass //className

endpackage
