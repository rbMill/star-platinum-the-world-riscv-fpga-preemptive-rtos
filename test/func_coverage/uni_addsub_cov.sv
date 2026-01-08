`ifdef VERILATOR
    `include "test/base_class/cover_pkg.sv"
    `include "include/param.sv"
`endif 

import cover_pkg::*;
package uni_addsub_pkg;
    
    class uni_addsub_cov extends cover_class;

        int int_cov_array_i[2][9][4];
        int int_cov_array_o[2][3];
        int fp_cov_array_i[2][2][5][16][4];
        int fp_cov_array_o[2][2][5][7];

        function new();
            super.new();
            foreach(int_cov_array_i[mode, category, sign]) begin
                int_cov_array_i[mode][category][sign] = 0;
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
            while (ctrl inside {2, 3}) begin
                ctrl = $urandom;
            end

            `ifdef INT_ONLY
                while (!(ctrl inside {0,1})) begin
                    ctrl = $urandom % 2;
                end
            `elsif S_ONLY
                while (!(ctrl inside {4,5})) begin
                    ctrl = $urandom_range(4,5);
                end
            `elsif D_ONLY
                while (!(ctrl inside {6,7})) begin
                    ctrl = $urandom_range(6,7);
                end
            `endif

            `ifdef RNE_ONLY
                rm = 0;
            `endif

            if (rm > 4) begin
                rm   = $urandom_range(4);
            end

            if (ctrl inside {0, 1}) begin
                op_a = {32'd0, intA};
                op_b = {32'd0, intB};
            end
            else if (ctrl inside {4, 5}) begin
                s_expA = (s_expA == 255) ? $urandom_range(254) : s_expA;
                s_expB = (s_expB == 255) ? $urandom_range(254) : s_expB;
                op_a = {signA, 3'd0, s_expA, s_mantA, 29'd0};
                op_b = {signB, 3'd0, s_expB, s_mantB, 29'd0};
            end
            else begin
                d_expA = (d_expA == 2047) ? $urandom_range(2046) : d_expA;
                d_expB = (d_expB == 2047) ? $urandom_range(2046) : d_expB;
                op_a = {signA, d_expA, d_mantA};
                op_b = {signB, d_expB, d_mantB};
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
                int_normal_o      = IsIntNormal(dut_out[31:0]);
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

        function void print_cover();
            int folder_stat = $system({"mkdir test/coverage_results 2>nul"});
            int file = $fopen("test/coverage_results/uni_addsub_cov.txt");
            if(file == 0) begin
                $error("CANNOT CREATE COVERAGE RESULT TXT");
            end
            
            $fdisplay(file, "COVERAGE RESULT");
            $fdisplay(file, "   INTEGER_i");
            for (int mode = 0; mode < 2; mode++) begin
                $fdisplay(file, "       %s", op_mode_category[mode]);
                for(int category = 0; category < 9; category++) begin
                    $fdisplay(file, "           %s", int_category_i[category]);
                    for(int sign = 0; sign < 4; sign++) begin
                        $fdisplay(file, "               %-10s = %d", 
                            sign_category[sign], int_cov_array_i[mode][category][sign]);
                    end
                end
            end

            $fdisplay(file, "   INTEGER_o");
            for (int mode = 0; mode < 2; mode++) begin
                $fdisplay(file, "       %s", op_mode_category[mode]);
                for(int category = 0; category < 3; category++) begin
                    $fdisplay(file, "           %-16s = %d", 
                        int_category_o[category], fp_cov_array_o[mode][category]);
                end
            end
            
            $fdisplay(file, "   FLOATING POINT_i");
            for (int isDouble = 0; isDouble < 2; isDouble++) begin
                $fdisplay(file, "       %s", fp_datatype[isDouble]);
                for (int mode = 0; mode < 2; mode++) begin
                        $fdisplay(file, "           %s", op_mode_category[mode]);
                    for(int round = 0; round < 5; round++) begin
                            $fdisplay(file, "               %s", fp_roundmode[round]);
                        for(int category = 0; category < 16; category++)begin
                            $fdisplay(file, "                   %s", fp_category_i[category]);
                            for(int sign = 0; sign < 4; sign++) begin
                                $fdisplay(file, "                       %-10s = %d", 
                                    sign_category[sign], fp_cov_array_i[isDouble][mode][round][category][sign]);
                            end
                        end
                    end
                end
            end

            $fdisplay(file, "   FLOATING POINT_o");
            for (int isDouble = 0; isDouble < 2; isDouble++) begin
                $fdisplay(file, "       %s", fp_datatype[isDouble]);
                for (int mode = 0; mode < 2; mode++) begin
                        $fdisplay(file, "           %s", op_mode_category[mode]);
                    for(int round = 0; round < 5; round++) begin
                            $fdisplay(file, "               %s", fp_roundmode[round]);
                        for(int category = 0; category < 7; category++)begin
                            $fdisplay(file, "                   %-24s = %d",
                                fp_category_i[category], fp_cov_array_o[isDouble][mode][round][category]);
                        end
                    end
                end
            end

        $fclose(file);

        endfunction

    endclass //className

endpackage
