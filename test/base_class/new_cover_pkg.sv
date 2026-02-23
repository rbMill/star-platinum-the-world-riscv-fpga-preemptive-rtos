
`ifdef VERILATOR
    `include "include/param.sv"
    `include "test/base_class/new_randomizer_pkg.sv"
`endif 

package new_cover_pkg;
import new_randomizer_pkg::*;
import param::*;

    class new_cover_class extends new_rand_class;

        // Integer Input Conditions
        bit int_norm_a;
        bit int_norm_b;
        bit int_zero_a;
        bit int_zero_b;
        bit int_corner_a;
        bit int_corner_b;
        // Integer Output Conditions
        bit int_normal_o;
        bit int_zero_o;
        bit int_corner_o;

        // Floating Point Input Conditions
        bit fp_norm_a;
        bit fp_norm_b;
        bit fp_subnorm_a;
        bit fp_subnorm_b;
        bit fp_zero_a;
        bit fp_zero_b;
        bit fp_s_corner_a;
        bit fp_s_corner_b;
        bit fp_d_corner_a;
        bit fp_d_corner_b;
        bit fp_s_qnan_a;
        bit fp_s_qnan_b;
        bit fp_d_qnan_a;
        bit fp_d_qnan_b;
        bit fp_s_snan_a;
        bit fp_s_snan_b;
        bit fp_d_snan_a;
        bit fp_d_snan_b;
        bit fp_s_inf_a;
        bit fp_s_inf_b;
        bit fp_d_inf_a;
        bit fp_d_inf_b;

        // Floating Point Output Conditions
        bit fp_norm_o;
        bit fp_subnorm_o;
        bit fp_zero_o;
        bit fp_s_corner_o;
        bit fp_d_corner_o;
        bit fp_s_cnan_o;
        bit fp_d_cnan_o;
        bit fp_overflow;
        bit fp_underflow;
        bit fp_inexact;
        bit fp_invalid;
        
        // Intermediate variables for the sample method
        bit isDouble;
        int op_mode;
        int int_cat_i;
        int int_cat_o;
        int int_sign_cat;
        int fp_cat_a;
        int fp_cat_b;
        int fp_cat_o;
        int fp_sign_cat;

        int int_covered_count_i;
        int int_covered_count_o;
        int int_total_count_i;
        int int_total_count_o;
        int fps_covered_count_i;
        int fps_covered_count_o;
        int fpd_covered_count_i;
        int fpd_covered_count_o;
        int fp_total_count_i;
        int fp_total_count_o;

        real int_cov_percent;
        real fps_cov_percent;
        real fpd_cov_percent;

        // String Arrays for each Category
        string op_mode_category[] = '{
            "ADDITION",
            "SUBTRACTION"
        };
        
        string int_category_i[] = '{ 
            "INT_NORMAL_x_NORMAL",
            "INT_NORMAL_x_ZERO",
            "INT_NORMAL_x_CORNER_CASE",
            "INT_ZERO_x_NORMAL",
            "INT_ZERO_x_ZERO",
            "INT_ZERO_x_CORNER_CASE",
            "INT_CORNER_CASE_x_NORMAL",
            "INT_CORNER_CASE_x_ZERO",
            "INT_CORNER_CASE_x_CORNER_CASE",
            "INVALID CATEGORY"
        };

        string int_category_o[] = '{ 
            "INT_NORMAL",
            "INT_ZERO",
            "INT_CORNER_CASE",
            "INVALID CATEGORY"
        };

        string fp_datatype[] = '{
            "SINGLE",
            "DOUBLE"
        };
        
        string fp_roundmode[] = '{
            "ROUND TO THE NEAREST, TIES TO EVEN",
            "ROUND TO ZERO",
            "ROUND TO NEGATIVE INFINITY",
            "ROUND TO POSITIVE INFINITY",
            "ROUND TO THE NEAREST, TIES TO MAX MAGNITUDE"
        };

        string fp_category_i[] = '{
            "NORMAL",
            "ZERO",
            "SUBNORMAL",
            "CORNER_CASE",
            "QNAN",
            "SNAN",
            "INFINITY",
            "INVALID CATEGORY"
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
            "FP_INVALID",
            "INVALID CATEGORY"
        };

        string sign_category[] = '{ 
            "POS_x_POS",
            "POS_x_NEG",
            "NEG_x_POS",
            "NEG_x_NEG",
            "INVALID CATEGORY"
        };

        function new();
            super.new();
        endfunction //new()

        function automatic bit IsIntNormal(int in);
            return !(in inside {0, INT32_MAX, INT32_MIN});
        endfunction

        function automatic bit IsIntCornerCase(int in, bit isSigned = 1);
            return ((in inside {INT32_MAX, INT32_MIN}  &&  isSigned) || 
                    (in inside {0        , {32{1'b1}}} && !isSigned));
        endfunction

        function automatic bit IsSingleNormal(bit [63:0] in);
            int bit64to32 = {in[63], in[59 -: 8], in[51 -: 23]};
            return  ((bit64to32 > S_POS_SUBNORM_H) && (bit64to32 < S_MOSTPOS)) || 
                    ((bit64to32 > S_NEG_SUBNORM_H) && (bit64to32 < S_MOSTNEG));
        endfunction

        function automatic bit IsSingleSubnormal(bit [63:0] in);
            int bit64to32 = {in[63], in[59 -: 8], in[51 -: 23]};
            return  ((bit64to32 >= S_POS_SUBNORM_L) && (bit64to32 <= S_POS_SUBNORM_H)) || 
                    ((bit64to32 >= S_NEG_SUBNORM_L) && (bit64to32 <= S_NEG_SUBNORM_H));
        endfunction

        function automatic bit IsSingleZero(bit [63:0] in);
            int bit64to32 = {in[63], in[59 -: 8], in[51 -: 23]};
            return  ((bit64to32 == S_POS_ZERO) || (bit64to32 == S_NEG_ZERO));
        endfunction

        function automatic bit IsSingleCornerCase(bit [63:0] in);
            int bit64to32 = {in[63], in[59 -: 8], in[51 -: 23]};
            return  ((bit64to32 == S_MOSTPOS) || (bit64to32 == S_MOSTNEG));
        endfunction

        function automatic bit IsSingleQNAN(bit [63:0] in);
            int bit64to32 = {in[63], in[59 -: 8], in[51 -: 23]};
            return (&bit64to32[30:22]);
        endfunction

        function automatic bit IsSingleSNAN(bit [63:0] in);
            int bit64to32 = {in[63], in[59 -: 8], in[51 -: 23]};
            return (&bit64to32[30:23] && ~bit64to32[22] && |bit64to32[21:0]);
        endfunction

        function automatic bit IsSingleCNAN(bit [63:0] in);
            int bit64to32 = {in[63], in[59 -: 8], in[51 -: 23]};
            return (&bit64to32[30:23] && bit64to32[22] && bit64to32[21:0] == 0);
        endfunction

        function automatic bit IsSingleInf(bit [63:0] in);
            int bit64to32 = {in[63], in[59 -: 8], in[51 -: 23]};
            return (&bit64to32[30:23] && (bit64to32[22:0] == 0));
        endfunction

        function automatic bit IsDoubleNormal(bit [63:0] in);
            return  ((in > D_POS_SUBNORM_H) && (in < D_MOSTPOS)) || 
                    ((in > D_NEG_SUBNORM_H) && (in < D_MOSTNEG));
        endfunction

        function automatic bit IsDoubleSubnormal(bit [63:0] in);
            return  (in inside {[D_POS_SUBNORM_L:D_POS_SUBNORM_H]}) || 
                    (in inside {[D_NEG_SUBNORM_L:D_NEG_SUBNORM_H]});
        endfunction

        function automatic bit IsDoubleZero(bit [63:0] in);
            return  ((in == D_POS_ZERO) || (in == D_NEG_ZERO));
        endfunction

        function automatic bit IsDoubleCornerCase(bit [63:0] in);
            return  ((in == D_MOSTPOS) || (in == D_MOSTNEG));
        endfunction

        function automatic bit IsDoubleQNAN(bit [63:0] in);
            return (&in[62:51]);
        endfunction

        function automatic bit IsDoubleSNAN(bit [63:0] in);
            return (&in[62:52] && ~in[51] && |in[50:0]);
        endfunction

        function automatic bit IsDoubleInf(bit [63:0] in);
            return (&in[62:52] && (in[51:0] == 0));
        endfunction

        function automatic bit IsDoubleCNAN(bit [63:0] in);
            return (&in[62:52] && in[51] && in[50:0] == 0);
        endfunction

        function automatic bit[1:0] WhichIntSignCategory(int signed inA, int signed inB);
            return {(inA < 0), (inB < 0)};
        endfunction

        function automatic bit[1:0] WhichFPSignCategory(bit [63:0] inA, bit [63:0] inB);
            return {inA[63], inB[63]};
        endfunction

        function automatic int WhichIntCategory_i();
            bit [2:0] categoryA = {int_norm_a, int_zero_a, int_corner_a};
            bit [2:0] categoryB = {int_norm_b, int_zero_b, int_corner_b}; 
            case ({categoryA, categoryB})
                6'b100_100: return 0; 
                6'b100_010: return 1; 
                6'b100_001: return 2; 
                6'b010_100: return 3; 
                6'b010_010: return 4; 
                6'b010_001: return 5; 
                6'b001_100: return 6; 
                6'b001_010: return 7; 
                6'b001_001: return 8; 
                default:    return 9;
            endcase
        endfunction

        function automatic int WhichIntCategory_o();
            case ({int_normal_o, int_zero_o, int_corner_o})
                3'b100  :   return 0; 
                3'b010  :   return 1; 
                3'b001  :   return 2; 
                default :   return 3; 
            endcase
        endfunction

        function automatic int WhichFPCategory_i(bit isDouble, bit isOpA);
            bit corner_a;
            bit corner_b;
            bit qnan_a;
            bit qnan_b;
            bit snan_a;
            bit snan_b;
            bit inf_a;
            bit inf_b;
            bit [6:0] categoryA;
            bit [6:0] categoryB;
            bit [6:0] whichOpCategory;
            if (isOpA) begin
                corner_a = isDouble ? fp_d_corner_a : fp_s_corner_a;
                qnan_a   = isDouble ? fp_d_qnan_a   : fp_s_qnan_a;
                snan_a   = isDouble ? fp_d_snan_a   : fp_s_snan_a;
                inf_a    = isDouble ? fp_d_inf_a    : fp_s_inf_a;
                categoryA = {fp_norm_a, fp_zero_a, fp_subnorm_a, corner_a, qnan_a, snan_a, inf_a};
            end
            else begin
                corner_b = isDouble ? fp_d_corner_b : fp_s_corner_b;
                qnan_b   = isDouble ? fp_d_qnan_b   : fp_s_qnan_b;
                snan_b   = isDouble ? fp_d_snan_b   : fp_s_snan_b;
                inf_b    = isDouble ? fp_d_inf_b    : fp_s_inf_b;
                categoryB = {fp_norm_b, fp_zero_b, fp_subnorm_b, corner_b, qnan_b, snan_b, inf_b};
            end
            
            whichOpCategory = isOpA ? categoryA : categoryB;
            case (whichOpCategory)
                7'b000_0001 :  return 6;
                7'b000_0010 :  return 5;
                7'b000_0100 :  return 4;
                7'b000_1000 :  return 3;
                7'b001_0000 :  return 2;
                7'b010_0000 :  return 1;
                7'b100_0000 :  return 0;
                default     :  return 7;
            endcase
        endfunction

        function automatic int WhichFPCategory_o(bit isDouble);
            bit corner = isDouble ? fp_d_corner_o : fp_s_corner_o;
            bit cnan   = isDouble ? fp_d_cnan_o   : fp_s_cnan_o;
            case ({ fp_norm_o, fp_subnorm_o, fp_zero_o, corner, cnan})
                5'b0_0001 :  return 4;
                5'b0_0010 :  return 3;
                5'b0_0100 :  return 2;
                5'b0_1000 :  return 1;
                5'b1_0000 :  return 0;
                default   :  return 5;
            endcase
        endfunction

    endclass //cover extends rand_class

endpackage
