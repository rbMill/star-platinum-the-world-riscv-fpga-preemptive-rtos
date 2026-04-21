import params::*;

package cov_cat_pkg;

    class cov_cat;

        function int GetIntCategory(input int in);
            
            case (in) inside
                [int_cov_start[ 0] :int_cov_end[ 0]] : return  0;
                [int_cov_start[ 1] :int_cov_end[ 1]] : return  1;
                [int_cov_start[ 2] :int_cov_end[ 2]] : return  2;
                [int_cov_start[ 3] :int_cov_end[ 3]] : return  3;
                [int_cov_start[ 4] :int_cov_end[ 4]] : return  4;
                [int_cov_start[ 5] :int_cov_end[ 5]] : return  5;
                [int_cov_start[ 6] :int_cov_end[ 6]] : return  6;
                [int_cov_start[ 7] :int_cov_end[ 7]] : return  7;
                [int_cov_start[ 8] :int_cov_end[ 8]] : return  8;
                [int_cov_start[ 9] :int_cov_end[ 9]] : return  9;
                [int_cov_start[10] :int_cov_end[10]] : return 10;
                [int_cov_start[11] :int_cov_end[11]] : return 11;
                [int_cov_start[12] :int_cov_end[12]] : return 12;
                [int_cov_start[13] :int_cov_end[13]] : return 13;
                [int_cov_start[14] :int_cov_end[14]] : return 14;
                [int_cov_start[15] :int_cov_end[15]] : return 15;
                [int_cov_start[16] :int_cov_end[16]] : return 16;
                [int_cov_start[17] :int_cov_end[17]] : return 17;
                [int_cov_start[18] :int_cov_end[18]] : return 18;
                [int_cov_start[19] :int_cov_end[19]] : return 19;
                [int_cov_start[20] :int_cov_end[20]] : return 20;
                [int_cov_start[21] :int_cov_end[21]] : return 21;
                default: return 22;
            endcase
            
        endfunction

        function int GetExpCategory(input bit [10:0] exp, input bit isDouble);
            
            case (isDouble)
                1: begin
                    case (exp) inside
                        [fp64_cov_exp_start[0] :fp64_cov_exp_end[0]] : return 0;
                        [fp64_cov_exp_start[1] :fp64_cov_exp_end[1]] : return 1;
                        [fp64_cov_exp_start[2] :fp64_cov_exp_end[2]] : return 2;
                        [fp64_cov_exp_start[3] :fp64_cov_exp_end[3]] : return 3;
                        [fp64_cov_exp_start[4] :fp64_cov_exp_end[4]] : return 4;
                        [fp64_cov_exp_start[5] :fp64_cov_exp_end[5]] : return 5;
                        [fp64_cov_exp_start[6] :fp64_cov_exp_end[6]] : return 6;
                        default: return 7;
                    endcase
                end
                0: begin
                    case (exp[0 +: 8]) inside
                        [fp32_cov_exp_start[0] :fp32_cov_exp_end[0]] : return 0;
                        [fp32_cov_exp_start[1] :fp32_cov_exp_end[1]] : return 1;
                        [fp32_cov_exp_start[2] :fp32_cov_exp_end[2]] : return 2;
                        [fp32_cov_exp_start[3] :fp32_cov_exp_end[3]] : return 3;
                        [fp32_cov_exp_start[4] :fp32_cov_exp_end[4]] : return 4;
                        [fp32_cov_exp_start[5] :fp32_cov_exp_end[5]] : return 5;
                        [fp32_cov_exp_start[6] :fp32_cov_exp_end[6]] : return 6;
                        default: return 7;
                    endcase
                end
            endcase
            
        endfunction

        function int GetMantCategory(input bit [51:0] mant, input bit isDouble);
        
            case (isDouble)
                1: begin
                    case (mant) inside
                        [fp64_cov_mant_start[0] :fp64_cov_mant_end[0]] : return 0;
                        [fp64_cov_mant_start[1] :fp64_cov_mant_end[1]] : return 1;
                        [fp64_cov_mant_start[2] :fp64_cov_mant_end[2]] : return 2;
                        [fp64_cov_mant_start[3] :fp64_cov_mant_end[3]] : return 3;
                        [fp64_cov_mant_start[4] :fp64_cov_mant_end[4]] : return 4;
                        [fp64_cov_mant_start[5] :fp64_cov_mant_end[5]] : return 5;
                        default: return 6;
                    endcase
                end
                0: begin
                    case (mant[0 +: 23]) inside
                        [fp32_cov_mant_start[0] :fp32_cov_mant_end[0]] : return 0;
                        [fp32_cov_mant_start[1] :fp32_cov_mant_end[1]] : return 1;
                        [fp32_cov_mant_start[2] :fp32_cov_mant_end[2]] : return 2;
                        [fp32_cov_mant_start[3] :fp32_cov_mant_end[3]] : return 3;
                        [fp32_cov_mant_start[4] :fp32_cov_mant_end[4]] : return 4;
                        [fp32_cov_mant_start[5] :fp32_cov_mant_end[5]] : return 5;
                        default: return 6;
                    endcase
                end
            endcase

        endfunction

        function int Count1s(input bit [51:0] in);
            
            int one_counter = 0;
            
            for (int i = 0; i <= 51 ; i++ ) begin
                one_counter += in[i];
            end

            if (one_counter == 1) begin
                return 2;
            end
            else if (one_counter == 3) begin
                return 3;
            end
            else begin
                return 8;
            end

        endfunction

    endclass
    
endpackage