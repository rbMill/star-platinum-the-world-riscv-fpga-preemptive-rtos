`ifdef VERILATOR
    `include "test/base_class/cover_pkg.sv"
    `include "include/param.sv"
    `include "include/typedefs.sv"
`endif 

import typedefs::*;
import cover_pkg::*;
import param::MIN_COVER;

package uni_fma_cov_pkg;
    
    class uni_fma_cov extends cover_class;

        /*
            MODES       OPERATION 
            0           Add       
            1           Sub       
            2           Mul       
            3           Mulh      
            4           MulhSU    
            5           MulhU     
            6           LT        
            7           LTU         
            8           GTEQ
            9           GTEQU
            10          EQ
            11          NEQ
            12          FPS_ADD
            13          FPS_SUB
            14          FPS_MUL
            15          FPS_MAdd
            16          FPS_MSub
            17          FPS_NMAdd
            18          FPS_NMSub
            19          FPD_ADD
            20          FPD_SUB
            21          FPD_MUL
            22          FPD_MAdd
            23          FPD_MSub
            24          FPD_NMAdd
            25          FPD_NMSub
        */
        rand bit [4:0] ctrl;

             bit [10:0] expC;
             bit [10:0] expC_buf;
             bit [51:0] mantC;
             bit [51:0] mantC_buf;
             bit        signC;
             bit [63:0] op_c;

        `ifdef DOUBLE
             int        constraint_isDoubleOnly = 1;
        `elsif SINGLE
             int        constraint_isDoubleOnly = 0;
        `else
             int        constraint_isDoubleOnly = 2;
        `endif
        
        typedef enum int { 
            FPC_NORM,
            FPC_ZERO,
            FPC_SUBNORM,
            FPC_CORNER,
            FPC_MAGEQUAL,
            FPC_EQUAL,
            FPC_UNDERFLOW    
        } fpc_coverpoint_t;

        fpc_coverpoint_t fpc_d_covpoint;
        fpc_coverpoint_t fpc_s_covpoint;

        string op_mode_category[] = '{
            "INT_ADD",
            "INT_SUB",
            "INT_MUL",
            "INT_MULH",
            "INT_MULHSU",
            "INT_MULHU",
            "INT_LT",
            "INT_LTU",
            "INT_GTEQ",
            "INT_GTEQU",
            "INT_EQ",
            "INT_NEQ",
            "INVALID OP"
        };

        string fp_op_mode_category[] = '{
            "FP_ADD",
            "FP_SUB",
            "FP_MUL",
            "FP_MUL-ADD",
            "FP_MUL-SUB",
            "FP_NEG-MUL-ADD",
            "FP_NEG-MUL-SUB",
            "INVALID OP"
        };

        string fpc_cat_str[] = '{ 
            "FPC_NORM",
            "FPC_ZERO",
            "FPC_SUBNORM",
            "FPC_CORNER"
        };

        string sign_category[] = '{ 
            "POSC_x_POSB_x_POSA",
            "POSC_x_POSB_x_NEGA",
            "POSC_x_NEGB_x_POSA",
            "POSC_x_NEGB_x_NEGA",
            "NEGC_x_POSB_x_POSA",
            "NEGC_x_POSB_x_NEGA",
            "NEGC_x_NEGB_x_POSA",
            "NEGC_x_NEGB_x_NEGA",
            "INVALID CATEGORY"
        };

        bit fp_norm_c;
        bit fp_subnorm_c;
        bit fp_zero_c;
        bit fp_s_corner_c;
        bit fp_d_corner_c;

        int fpc_cat_i;
        int fpc_sign_cat;

        localparam int_mode              = 12;
        localparam inta_intb_category    = 9;
        localparam into_category         = 9;
        localparam fp_mode               = 7;
        localparam round_mode            = 5;
        localparam fp_datatype           = 2;
        localparam fpa_fpb_category      = 16;
        localparam fpc_category          = 4;
        localparam opa_opb_sign_category = 4;
        localparam opabc_sign_category   = 8;
        localparam fpo_category          = 7;

        int int_cov_array_i[int_mode][inta_intb_category][opa_opb_sign_category];
        int int_cov_array_o[int_mode][into_category];
        int fp_cov_array_i[fp_datatype][fp_mode][round_mode][fpa_fpb_category][fpc_category][opabc_sign_category];
        int fp_cov_array_o[fp_datatype][fp_mode][round_mode][fpo_category];

        constraint int_comp {
            ctrl inside {[6:11]};
        }

        constraint int_addsub {
            ctrl < 2;
        }

        constraint int_mul {
            ctrl inside {[2:5]};
        }

        constraint fp_addsub {
            constraint_isDoubleOnly == 2 -> ctrl inside {12, 13, 19, 20};
            constraint_isDoubleOnly == 1 -> ctrl inside {19, 20};
            constraint_isDoubleOnly == 0 -> ctrl inside {12, 13};
        }

        constraint fp_mul {
            constraint_isDoubleOnly == 2 -> ctrl inside {14, 21};
            constraint_isDoubleOnly == 1 -> ctrl == 21;
            constraint_isDoubleOnly == 0 -> ctrl == 14;
        }

        constraint fp_maddsub {
            constraint_isDoubleOnly == 2 -> ctrl inside {15, 16, 22, 23};
            constraint_isDoubleOnly == 1 -> ctrl inside {22, 23};
            constraint_isDoubleOnly == 0 -> ctrl inside {15, 16};
        }        

        constraint fp_nmaddsub {
            constraint_isDoubleOnly == 2 -> ctrl inside {17, 18, 24, 25};
            constraint_isDoubleOnly == 1 -> ctrl inside {24, 25};
            constraint_isDoubleOnly == 0 -> ctrl inside {17, 18};
        }

        constraint int_all {
            ctrl < 12;
        }
        constraint s_all {
            ctrl inside {[12:18]};
        }
        constraint d_all {
            ctrl inside {[19:25]};
        }
        constraint all {
            ctrl < 26; 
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
            
            foreach(fp_cov_array_i[isDouble, mode, round, category, opc_category, sign]) begin

                // For FP Mul/AddSub since it does not need OpC
                if ((mode < 3) && (opc_category < fpc_category)) begin
                    fp_cov_array_i[isDouble][mode][round][category][opc_category][4] = MIN_COVER;
                    fp_cov_array_i[isDouble][mode][round][category][opc_category][5] = MIN_COVER;
                    fp_cov_array_i[isDouble][mode][round][category][opc_category][6] = MIN_COVER;
                    fp_cov_array_i[isDouble][mode][round][category][opc_category][7] = MIN_COVER;
                end

                else begin
                    fp_cov_array_i[isDouble][mode][round][category][opc_category][sign] = 0;
                end

            end

            foreach(fp_cov_array_o[isDouble, mode, round, category]) begin
                fp_cov_array_o[isDouble][mode][round][category] = 0;
            end

        endfunction

        function void post_randomize();
            if (ctrl inside {[19:25]}) begin
                fp_manual_randomize(ctrl inside {[19:25]});
                fpd_counter += 1; 
            end
            else if (ctrl inside {[12:18]}) begin
                fp_manual_randomize(ctrl inside {[19:25]});
                fps_counter += 1; 
            end
            else begin
                int_counter += 1; 
                int_manual_randomize();
            end

            if (ctrl inside {[22:25], [15:18]}) begin
                fpc_manual_randomize(ctrl inside {[22:25]});
            end

        endfunction

        function void sample(bit [63:0] dut_out, bit [2:0] flags);
            op_mode     = ctrl;
            isDouble    = ctrl inside {[19:25]};
            categorize(dut_out, flags);

            if(ctrl < 12) begin
                int_cat_i    = WhichIntCategory_i();
                int_cat_o    = WhichIntCategory_o();
                int_sign_cat = WhichIntSignCategory(intA, intB);
                int_cov_array_i[op_mode][int_cat_i][int_sign_cat]++;
                int_cov_array_o[op_mode][int_cat_o]++;
            end
            else begin
                fp_cat_i     = WhichFPCategory_i(isDouble); 
                fp_cat_o     = WhichFPCategory_o(isDouble); 
                fp_sign_cat  = WhichFPSignCategory(op_a, op_b, op_c); 
                fp_cov_array_i[isDouble][op_mode][rm][fp_cat_i][fpc_cat_i][fp_sign_cat]++;
                fp_cov_array_o[isDouble][op_mode][rm][fp_cat_o]++;
                fp_cov_array_o[isDouble][op_mode][rm][4] += flags[2];
                fp_cov_array_o[isDouble][op_mode][rm][5] += flags[1];
                fp_cov_array_o[isDouble][op_mode][rm][6] += flags[0];
            end

        endfunction

        function void categorize(bit [63:0] dut_out, bit [2:0] flags);
            
            if (ctrl < 12) begin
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
            else if (ctrl inside {[12:18]}) begin
                fp_norm_a       = IsSingleNormal(op_a);
                fp_norm_b       = IsSingleNormal(op_b);
                fp_norm_c       = IsSingleNormal(op_c);
                fp_subnorm_a    = IsSingleSubnormal(op_a);
                fp_subnorm_b    = IsSingleSubnormal(op_b);
                fp_subnorm_c    = IsSingleSubnormal(op_c);
                fp_zero_a       = IsSingleZero(op_a);
                fp_zero_b       = IsSingleZero(op_b);
                fp_zero_c       = IsSingleZero(op_c);
                fp_s_corner_a   = IsSingleCornerCase(op_a);
                fp_s_corner_b   = IsSingleCornerCase(op_b);
                fp_s_corner_c   = IsSingleCornerCase(op_c);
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
                fp_norm_c       = IsDoubleNormal(op_c);
                fp_subnorm_a    = IsDoubleSubnormal(op_a);
                fp_subnorm_b    = IsDoubleSubnormal(op_b);
                fp_subnorm_c    = IsDoubleSubnormal(op_c);
                fp_zero_a       = IsDoubleZero(op_a);
                fp_zero_b       = IsDoubleZero(op_b);
                fp_zero_c       = IsDoubleZero(op_c);
                fp_d_corner_a   = IsDoubleCornerCase(op_a);
                fp_d_corner_b   = IsDoubleCornerCase(op_b);
                fp_d_corner_c   = IsDoubleCornerCase(op_c);
                fp_norm_o       = IsDoubleNormal(dut_out);
                fp_subnorm_o    = IsDoubleSubnormal(dut_out);
                fp_zero_o       = IsDoubleZero(dut_out);
                fp_d_corner_o   = IsDoubleCornerCase(dut_out);
                fp_overflow     = flags[2];
                fp_underflow    = flags[1];
                fp_inexact      = flags[0];                
            end
            
            if (ctrl inside {[22:25], [19:22]}) begin
                fpc_cat_i       = WhichFPC_Category(isDouble);
                fpc_sign_cat    = op_c[63];
            end
            else begin
                fpc_cat_i       = 0;
                fpc_sign_cat    = 0;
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
                for (int mode = 0; mode < int_mode; mode++) begin
                    $display("       %s", op_mode_category[mode]);
                    for(int category = 0; category < inta_intb_category; category++) begin
                        $display("           %s", int_category_i[category]);
                        for(int sign = 0; sign < opa_opb_sign_category; sign++) begin
                            $display("               %-10s = %d", 
                                sign_category[sign], int_cov_array_i[mode][category][sign]);
                        end
                    end
                end

                $display("\n   INTEGER_o");
                for (int mode = 0; mode < int_mode; mode++) begin
                    $display("       %s", op_mode_category[mode]);
                    for(int category = 0; category < 3; category++) begin
                        $display("           %-16s = %d", 
                            int_category_o[category], int_cov_array_o[mode][category]);
                    end
                end
                
                $display("\n   FLOATING POINT_i");
                for (int isDouble = 0; isDouble < 2; isDouble++) begin
                    $display("       %s", fp_datatype[isDouble]);
                    for (int mode = 0; mode < fp_mode; mode++) begin
                            $display("           %s", fp_op_mode_category[mode]);
                        for(int round = 0; round < round_mode; round++) begin
                                $display("               %s", fp_roundmode[round]);
                            for(int category = 0; category < fpa_fpb_category; category++)begin
                                $display("                   %s", fp_category_i[category]); 
                                for(int opc_cat = 0; opc_cat < fpc_category; opc_cat++) begin
                                    $display("                       %s", fpc_cat_str[opc_cat]);
                                    for(int sign = 0; sign < opabc_sign_category; sign++) begin
                                        $display("                          %-20s = %d", 
                                            sign_category[sign], fp_cov_array_i[isDouble][mode][round][category][opc_cat][sign]);
                                    end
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

            foreach(fp_cov_array_i[isDouble, mode, round, category, opc_cat, sign]) begin
                fpd_covered_count_i +=  isDouble && (fp_cov_array_i[isDouble][mode][round][category][opc_cat][sign] >= min_cover);
                fps_covered_count_i += !isDouble && (fp_cov_array_i[isDouble][mode][round][category][opc_cat][sign] >= min_cover);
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

        // So no need to rely on the constraint solver for FP input generations
        function void fpc_manual_randomize(bit isDouble = 1, fpc_coverpoint_t whichDoubleCov = fpc_d_covpoint, 
                                                            fpc_coverpoint_t whichSingleCov = fpc_s_covpoint);
            
            signC       = $urandom;
            expC_buf    = $urandom;
            mantC_buf   = {2{$urandom}};

            // FOR DOUBLE
            if (isDouble) begin
                case (whichDoubleCov)
                    FPC_NORM: begin
                        expC_buf= expC_buf % {11{1'b1}};
                        expC  = expC_buf > 0 ? expC_buf : 1;
                        mantC = 52'(mantC_buf) % {52{1'b1}};
                    end
                    FPC_ZERO: begin
                        {expC, mantC} = 0;
                    end
                    FPC_SUBNORM: begin
                        expC  = 0;
                        mantC = (mantC_buf == 0) ? 1 : mantC_buf;
                    end
                    FPC_CORNER: begin
                        expC  = 11'b111_1111_1110;
                        mantC = {52{1'b1}};
                    end
                    FPC_MAGEQUAL: begin
                        expC  = expA;
                        mantC = mantA;
                    end
                    FPC_EQUAL: begin
                        signC = signA;
                        expC  = expA;
                        mantC = mantA;
                    end
                    FPC_UNDERFLOW: begin
                        expC_buf = 0;
                        mantC = 52'(mantC_buf) % {52{1'b1}};
                    end
                endcase

                op_c = {signC, expC, mantC};

                // ENSURES ALL DOUBLE COVERPOINTS ARE COVERED
                if (fpd_counter % (fp_counter_div/4) == ((fp_counter_div/4) - 1)) begin
                    fpc_d_covpoint = fpc_d_covpoint.next();
                end 

            end

            // FOR SINGLE
            else begin
                case (whichSingleCov)
                    FPC_NORM: begin
                        expC_buf= expC_buf % {3'd0, {8{1'b1}}};
                        expC  = expC_buf > 0 ? expC_buf : 1;
                        mantC = 52'(mantC_buf) % {29'd0, {23{1'b1}}};
                    end
                    FPC_ZERO: begin
                        {expC, mantC} = 0;
                    end
                    FPC_SUBNORM: begin
                        expC  = 0;
                        mantC = (mantC_buf == 0) ? 1 : mantC_buf;
                    end
                    FPC_CORNER: begin
                        expC  = 11'b000_1111_1110;
                        mantC = {29'd0, {23{1'b1}}};
                    end
                    FPC_MAGEQUAL: begin
                        expC  = expA;
                        mantC = mantA;
                    end
                    FPC_EQUAL: begin
                        signC = signA;
                        expC  = expA;
                        mantC = mantA;
                    end
                    FPC_UNDERFLOW: begin
                        expC_buf= expC_buf % {3'd0, {8{1'b1}}};
                        expC  = expC_buf > 0 ? expC_buf : 1;
                        mantC = 52'(mantC_buf) % {29'd0, {23{1'b1}}};
                    end
                endcase

                op_c = {signC, expC, mantC[22:0], 29'd0};

                // ENSURES ALL SINGLE COVERPOINTS ARE COVERED
                if (fps_counter % (fp_counter_div/4) == ((fp_counter_div/4) - 1)) begin
                    fpc_s_covpoint = fpc_s_covpoint.next();
                end 

            end

        endfunction

        function automatic int WhichFPC_Category(bit isDouble);
            bit corner = isDouble ? fp_d_corner_c : fp_s_corner_c;
            case ({ fp_norm_c, fp_subnorm_c, fp_zero_c, corner})
                4'b1000 :   return 0;
                4'b0100 :   return 1;
                4'b0010 :   return 2;
                4'b0001 :   return 3;
                default:    return 7;
            endcase
        endfunction

        function automatic bit[2:0] WhichFPSignCategory(bit [63:0] inA, bit [63:0] inB, bit [63:0] inC);
            return {inC[63] ,inB[63], inA[63]};
        endfunction

    endclass //className

endpackage
