`ifdef VERILATOR
    `include "include/typedefs.sv"
    `include "include/param.sv"
`endif 

import typedefs::*;
import param::*;
package round_cov;

    class funccov_round;

        static  rand    bit [  GRSWIDTH-1:0] grs_i;
        static  rand    bit [   RMWIDTH-1:0] rm;
        static  rand    bit [  SM_WIDTH-1:0] unrounded_single;
        static  rand    bit [    MWIDTH-1:0] unrounded_double;
        static  rand    bit [    EWIDTH  :0] old_exp;
        static  randc   bit                  sign;
        static  randc   bit                  isDouble;
        static          bit [    MWIDTH-1:0] unrounded;
        
        static          bit print_cover_count = 0;
        int total_cov = 0;
        int zero_cov = 0;

        bit [EWIDTH  :0] exp_buf;
        bit [MWIDTH-1:0] unrounded_rounded_buf;

        bit nr_cond;
        bit zero_cond;
        bit of_cond;
        bit nof_cond;
        bit gt_cond;
        bit lt_cond;
        bit eq_cond;
        bit rne_cond;
        bit rtz_cond;
        bit rdn_cond;
        bit rup_cond;
        bit rmm_cond;
        bit of_flag_cond;
        bit uf_flag_cond;
        bit inx_flag_cond;

        typedef int ass_arr_t[string];

        ass_arr_t cov_i     = '{
            "nr"            : 0,     
            "of_r"          : 0,     
            "rne_nr"        : 0,
            "rne_zero"      : 0,
            "rne_gt_nof"    : 0,
            "rne_gt_of"     : 0,
            "rne_lt"        : 0,
            "rne_eq_nof_up" : 0,
            "rne_eq_of_up"  : 0,
            "rne_eq_down"   : 0,
            "rtz_nr"        : 0,
            "rtz_zero"      : 0,
            "rtz_nof"       : 0,
            "rtz_of"        : 0,
            "rdn_nr"        : 0,
            "rdn_zero"      : 0,
            "rdn_nof_up"    : 0,
            "rdn_of_up"     : 0,
            "rdn_down"      : 0,
            "rup_nr"        : 0,
            "rup_zero"      : 0,
            "rup_nof_up"    : 0,
            "rup_of_up"     : 0,
            "rup_down"      : 0,
            "rmm_nr"        : 0,
            "rmm_zero"      : 0,
            "rmm_gt_nof"    : 0,
            "rmm_gt_of"     : 0,
            "rmm_lt"        : 0,
            "rmm_eq_nof_up" : 0,
            "rmm_eq_of_up"  : 0,
            "overflow_flag" : 0,
            "inexact_flag"  : 0,
            "underflow_flag": 0
        };

        ass_arr_t cov_o     = '{
            "nr"            : 0,     
            "of_r"          : 0,     
            "rne_nr"        : 0,
            "rne_zero"      : 0,
            "rne_gt_nof"    : 0,
            "rne_gt_of"     : 0,
            "rne_lt"        : 0,
            "rne_eq_nof_up" : 0,
            "rne_eq_of_up"  : 0,
            "rne_eq_down"   : 0,
            "rtz_nr"        : 0,
            "rtz_zero"      : 0,
            "rtz_nof"       : 0,
            "rtz_of"        : 0,
            "rdn_nr"        : 0,
            "rdn_zero"      : 0,
            "rdn_nof_up"    : 0,
            "rdn_of_up"     : 0,
            "rdn_down"      : 0,
            "rup_nr"        : 0,
            "rup_zero"      : 0,
            "rup_nof_up"    : 0,
            "rup_of_up"     : 0,
            "rup_down"      : 0,
            "rmm_nr"        : 0,
            "rmm_zero"      : 0,
            "rmm_gt_nof"    : 0,
            "rmm_gt_of"     : 0,
            "rmm_lt"        : 0,
            "rmm_eq_nof_up" : 0,
            "rmm_eq_of_up"  : 0,
            "overflow_flag" : 0,
            "inexact_flag"  : 0,
            "underflow_flag": 0
        };



        function void post_randomize();
            unrounded = isDouble ? unrounded_double : {unrounded_single, 29'd0};
            old_exp   = isDouble ? old_exp : $urandom_range(255);
        endfunction

        function void sample(   bit isOutput, 
                                bit isSingle,
                                bit rup_flag, 
                                bit rdn_flag, 
                                bit [MWIDTH-1:0] rounded, 
                                bit [EWIDTH-1:0] new_exp,
                                bit              overflow,
                                bit              inexact,
                                bit              underflow,
                                ref ass_arr_t arr);

            exp_buf = isOutput ? new_exp : old_exp;
            unrounded_rounded_buf = isOutput ? rounded : (isDouble ? unrounded_double : {unrounded_single, 29'd0});
            
            nr_cond         = grs_i == 0;
            zero_cond       = (exp_buf == 0) && (unrounded_rounded_buf == 0);
            of_cond         = ((isDouble && (exp_buf >= 2047)) || (!isDouble && (exp_buf >= 255)));
            nof_cond        = ((isDouble && (exp_buf < 2047)) || (!isDouble && (exp_buf < 255)));
            gt_cond         = grs_i > 3'b100;
            lt_cond         = grs_i < 3'b100;
            eq_cond         = grs_i == 3'b100;
            rne_cond        = rm == RNE;
            rtz_cond        = rm == RTZ;
            rdn_cond        = rm == RDN;
            rup_cond        = rm == RUP;
            rmm_cond        = rm == RMM;

            arr["nr"]               = nr_cond                                       ? arr["nr"] + 1             : arr["nr"];
            arr["of_r"]             = of_cond                                       ? arr["of_r"] + 1           : arr["of_r"];
            arr["rne_nr"]           = (rne_cond && nr_cond)                         ? arr["rne_nr"] + 1         : arr["rne_nr"];
            arr["rne_zero"]         = (rne_cond && zero_cond)                       ? arr["rne_zero"] + 1       : arr["rne_zero"];
            arr["rne_gt_nof"]       = (rne_cond && gt_cond && nof_cond)             ? arr["rne_gt_nof"] + 1     : arr["rne_gt_nof"];
            arr["rne_gt_of"]        = (rne_cond && gt_cond && of_cond)              ? arr["rne_gt_of"] + 1      : arr["rne_gt_of"];
            arr["rne_lt"]           = (rne_cond && lt_cond)                         ? arr["rne_lt"] + 1         : arr["rne_lt"];
            arr["rne_eq_nof_up"]    = (rne_cond && eq_cond && nof_cond && rup_flag) ? arr["rne_eq_nof_up"] + 1  : arr["rne_eq_nof_up"];
            arr["rne_eq_of_up"]     = (rne_cond && eq_cond && of_cond && rup_flag)  ? arr["rne_eq_of_up"] + 1   : arr["rne_eq_of_up"];
            arr["rne_eq_down"]      = (rne_cond && eq_cond && rdn_flag)             ? arr["rne_eq_down"] + 1    : arr["rne_eq_down"];
            arr["rtz_nr"]           = (rtz_cond && nr_cond)                         ? arr["rtz_nr"] + 1         : arr["rtz_nr"];
            arr["rtz_zero"]         = (rtz_cond && zero_cond)                       ? arr["rtz_zero"] + 1       : arr["rtz_zero"];
            arr["rtz_nof"]          = (rtz_cond && nof_cond)                        ? arr["rtz_nof"] + 1        : arr["rtz_nof"];
            arr["rtz_of"]           = (rtz_cond && of_cond)                         ? arr["rtz_of"] + 1         : arr["rtz_of"];
            arr["rdn_nr"]           = (rdn_cond && nr_cond)                         ? arr["rdn_nr"] + 1         : arr["rdn_nr"];
            arr["rdn_zero"]         = (rdn_cond && zero_cond)                       ? arr["rdn_zero"] + 1       : arr["rdn_zero"];
            arr["rdn_nof_up"]       = (rdn_cond && nof_cond && rup_flag)            ? arr["rdn_nof_up"] + 1     : arr["rdn_nof_up"];
            arr["rdn_of_up"]        = (rdn_cond && of_cond && rup_flag)             ? arr["rdn_of_up"] + 1      : arr["rdn_of_up"];
            arr["rdn_down"]         = (rdn_cond && rdn_flag)                        ? arr["rdn_down"] + 1       : arr["rdn_down"];
            arr["rup_nr"]           = (rup_cond && nr_cond)                         ? arr["rup_nr"] + 1         : arr["rup_nr"];
            arr["rup_zero"]         = (rup_cond && zero_cond)                       ? arr["rup_zero"] + 1       : arr["rup_zero"];
            arr["rup_nof_up"]       = (rup_cond && nof_cond && rup_flag)            ? arr["rup_nof_up"] + 1     : arr["rup_nof_up"];
            arr["rup_of_up"]        = (rup_cond && of_cond && rup_flag)             ? arr["rup_of_up"] + 1      : arr["rup_of_up"];
            arr["rup_down"]         = (rup_cond && rdn_flag)                        ? arr["rup_down"] + 1       : arr["rup_down"];
            arr["rmm_nr"]           = (rmm_cond && nr_cond)                         ? arr["rmm_nr"] + 1         : arr["rmm_nr"];
            arr["rmm_zero"]         = (rmm_cond && zero_cond)                       ? arr["rmm_zero"] + 1       : arr["rmm_zero"];
            arr["rmm_gt_nof"]       = (rmm_cond && gt_cond && nof_cond)             ? arr["rmm_gt_nof"] + 1     : arr["rmm_gt_nof"];
            arr["rmm_gt_of"]        = (rmm_cond && gt_cond && of_cond)              ? arr["rmm_gt_of"] + 1      : arr["rmm_gt_of"];
            arr["rmm_lt"]           = (rmm_cond && lt_cond)                         ? arr["rmm_lt"] + 1         : arr["rmm_lt"];
            arr["rmm_eq_nof_up"]    = (rmm_cond && eq_cond && nof_cond && rup_flag) ? arr["rmm_eq_nof_up"] + 1  : arr["rmm_eq_nof_up"];
            arr["rmm_eq_of_up"]     = (rmm_cond && eq_cond && of_cond && rup_flag)  ? arr["rmm_eq_of_up"] + 1   : arr["rmm_eq_of_up"];
            arr["overflow_flag"]    = overflow                                      ? arr["overflow_flag"] + 1  : arr["overflow_flag"];
            arr["inexact_flag"]     = inexact                                       ? arr["inexact_flag"] + 1   : arr["inexact_flag"];
            arr["underflow_flag"]   = underflow                                     ? arr["underflow_flag"] + 1 : arr["underflow_flag"];

        endfunction

        function void print_cover(bit isSingle, int min_cover);
            
            int file = $fopen("coverage_report/round_cov.txt", (!print_cover_count ? "w" : "a"));
            string name = isSingle ? "Single" : "Double";
            
            total_cov = 0;
            zero_cov = 0;

            $fdisplay(file, "\nCoverage : %s", name);
            foreach(cov_i[keys]) begin
                $fdisplay(file, "i_%-15s %10d   o_%-15s %10d", keys, cov_i[keys], keys, cov_o[keys]);
                total_cov+=2;
                if (cov_i[keys] <= min_cover) zero_cov++;
                if (cov_o[keys] <= min_cover) zero_cov++;
            end
            $fdisplay(file, "Result : %5.2f%% (%d of %d)", (real'(total_cov-zero_cov)/total_cov)*100, total_cov-zero_cov, total_cov);

            print_cover_count++;
            $fclose(file);

        endfunction

    endclass //funccov_round

endpackage