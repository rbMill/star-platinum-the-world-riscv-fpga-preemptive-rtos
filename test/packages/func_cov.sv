import typedefs::*;
package func_cov;

    class funccov_norm;

        static  rand    bit [  GRSWIDTH-1:0] grs_i;
        static  rand    bit [  SM_WIDTH-1:0] unnormalized_single;
        static  rand    bit [    MWIDTH-1:0] unnormalized_double;
        static  rand    bit [    EWIDTH  :0] old_exp;
        static  randc   bit                  cin;
        static  randc   bit                  funct7_0;
        static          bit [FULL_WIDTH-1:0] unnormalized;

        int normal_i    = 0;
        int normal_o    = 0;
        int subnormal_i = 0;
        int subnormal_o = 0;
        int zero_i      = 0;
        int zero_o      = 0;
        int overflow_i  = 0;        // Overflow caused by exponent input
        int overflow_o  = 0;        // Overflow normalized
        int with_cin    = 0;
        int sub_cin     = 0;
        int zero_cin    = 0;
        int with_grs_i  = 0;
        int with_grs_o  = 0;
        int sub_grs_i   = 0;
        int sub_grs_o   = 0;
        int zero_grs_i  = 0;
        int zero_grs_o  = 0;

        int covercounts [$];

        function void post_randomize();

            if (funct7_0) begin
                unnormalized[                    2:0] = grs_i;
                unnormalized[FULL_WIDTH-3  -: MWIDTH] = unnormalized_double;
                unnormalized[FULL_WIDTH-2           ] = old_exp != 0;
                unnormalized[FULL_WIDTH-1           ] = cin;
            end
            else begin
                unnormalized                            = 0;                    // Next Lines will overwrite some of the bits
                unnormalized[FULL_WIDTH-3-SM_WIDTH -:3] = grs_i;
                unnormalized[FULL_WIDTH-3   -:SM_WIDTH] = unnormalized_single;
                unnormalized[FULL_WIDTH-2             ] = old_exp != 0;
                unnormalized[FULL_WIDTH-1             ] = cin;
            end

        endfunction

        static function void custom_unnormalized(   logic cin      = $urandom,
                                                    logic funct7_0 = $urandom,  
                                                    logic [SM_WIDTH-1:0] unnormalized_single  = {FACTOR{$urandom}}, 
                                                    logic [  MWIDTH-1:0] unnormalized_double  = {FACTOR{$urandom}}, 
                                                    logic [   EWIDTH :0] old_exp        = $urandom_range(2**12-1),
                                                    logic [         2:0] grs_i = $urandom);
            this.grs_i      = grs_i;
            this.funct7_0 = funct7_0;
            this.old_exp = old_exp;
            this.unnormalized_double = unnormalized_double;
            this.unnormalized_single = unnormalized_single;
            if (funct7_0) begin
                unnormalized[                    2:0] = grs_i;
                unnormalized[FULL_WIDTH-3  -: MWIDTH] = unnormalized_double;
                unnormalized[FULL_WIDTH-2           ] = old_exp != 0;
                unnormalized[FULL_WIDTH-1           ] = cin;
            end
            else begin
                unnormalized                            = 0;                    // Next Lines will overwrite some of the bits
                unnormalized[FULL_WIDTH-3-SM_WIDTH -:3] = grs_i;
                unnormalized[FULL_WIDTH-3   -:SM_WIDTH] = unnormalized_single;
                unnormalized[FULL_WIDTH-2             ] = old_exp != 0;
                unnormalized[FULL_WIDTH-1             ] = cin;
            end 
        endfunction

        function void sample(logic funct7_0,logic [  EWIDTH  :0] old_exp, logic [FULL_WIDTH-1:0] unnormalized,
                                            logic [  EWIDTH-1:0] new_exp, logic [          51:0] normalized,
                                            logic [GRSWIDTH-1:0] grs_o);

            if ((funct7_0 && (old_exp inside {[1:2046]})) || (!funct7_0 && (old_exp inside {[1:254]}))) begin
                normal_i++;
            end
            if ((funct7_0 && (new_exp inside {[1:2046]})) || (!funct7_0 && (new_exp inside {[1:254]}))) begin
                normal_o++;
            end
            if (unnormalized[FULL_WIDTH-1]) begin
                with_cin++;
            end
            if ((funct7_0 && (old_exp >= 2047 )) || (!funct7_0 && (old_exp >= 255))) begin
                overflow_i++;
            end
            if ((funct7_0 && (new_exp >= 2047 )) || (!funct7_0 && (new_exp >= 255))) begin
                overflow_o++;
            end
            if (grs_i > 0) begin
                with_grs_i++;
            end
            if (grs_o > 0) begin
                with_grs_o++;
            end
            if (old_exp == 0) begin
                if (funct7_0) begin
                    subnormal_i = (unnormalized_double > 0)                  ? subnormal_i + 1   : subnormal_i;
                    zero_i      = (unnormalized_double ==0)                  ? zero_i + 1        : zero_i;
                    sub_cin     = ((unnormalized_double > 0) && cin)         ? sub_cin + 1       : sub_cin;
                    zero_cin    = ((unnormalized_double== 0) && cin)         ? zero_cin + 1      : zero_cin;
                    sub_grs_i   = ((unnormalized_double > 0) && (grs_i > 0)) ? sub_grs_i + 1     : sub_grs_i;
                    zero_grs_i  = ((unnormalized_double== 0) && (grs_i > 0)) ? zero_grs_i + 1    : zero_grs_i;
                end
                else begin
                    subnormal_i = (unnormalized_single > 0)                  ? subnormal_i + 1  : subnormal_i;
                    zero_i      = (unnormalized_single ==0)                  ? zero_i + 1       : zero_i;
                    sub_cin     = ((unnormalized_single > 0) && cin)         ? sub_cin + 1      : sub_cin;
                    zero_cin    = ((unnormalized_single== 0) && cin)         ? zero_cin + 1     : zero_cin;
                    sub_grs_i   = ((unnormalized_single > 0) && (grs_i > 0)) ? sub_grs_i + 1    : sub_grs_i;
                    zero_grs_i  = ((unnormalized_single== 0) && (grs_i > 0)) ? zero_grs_i + 1   : zero_grs_i;
                end
            end

            if (new_exp == 0) begin
                if (funct7_0) begin
                    subnormal_o = normalized > 0 ? subnormal_o + 1   : subnormal_o;
                    zero_o      = normalized ==0 ? zero_o + 1        : zero_o;
                    zero_grs_o  = ((normalized== 0) && (grs_o > 0))          ? zero_grs_o + 1    : zero_grs_o;
                    sub_grs_o   = ((normalized > 0) && (grs_o > 0))          ? sub_grs_o + 1     : sub_grs_o;
                end
                else begin
                    subnormal_o = normalized[51 -: 23] > 0 ? subnormal_o + 1   : subnormal_o;
                    zero_o      = normalized[51 -: 23] ==0 ? zero_o + 1        : zero_o;
                    sub_grs_o   = ((normalized[51 -: 23] > 0) && (grs_o > 0))? sub_grs_o + 1    : sub_grs_o;
                    zero_grs_o  = ((normalized[51 -: 23]== 0) && (grs_o > 0))? zero_grs_o + 1   : zero_grs_o;
                end
            end


        endfunction

        function bit checkcover(int min_cover);
            covercounts = { normal_i, normal_o,
                            subnormal_i, subnormal_o,
                            zero_i, zero_o,
                            overflow_i, overflow_o,
                            with_cin,
                            sub_cin,
                            zero_cin,
                            with_grs_i,
                            with_grs_o,
                            sub_grs_i,
                            sub_grs_o,
                            zero_grs_i,
                            zero_grs_o};
            
            for (int i = 0 ; i < $size(covercounts) ; i++) begin
                if (covercounts[i] < min_cover) return 1;
            end

            return 0;

        endfunction

        function void print_cover();
            $display("Normal_i        %d", normal_i);
            $display("Normal_o        %d", normal_o);
            $display("Subnormal_i     %d", subnormal_i);
            $display("Subnormal_o     %d", subnormal_o);
            $display("Zero_i          %d", zero_i);
            $display("Zero_o          %d", zero_o);
            $display("Overflow_i      %d", overflow_i);
            $display("Overflow_o      %d", overflow_o);
            $display("With Cin        %d", with_cin);
            $display("SubXCin         %d", sub_cin);
            $display("ZeroXCin        %d", zero_cin);
            $display("With GRS_i      %d", with_grs_i);
            $display("SubXGRS_i       %d", sub_grs_i);
            $display("ZeroXGRS_i      %d", zero_grs_i);
            $display("With GRS_o      %d", with_grs_o);
            $display("SubXGRS_o       %d", sub_grs_o);
            $display("ZeroXGRS_o      %d", zero_grs_o);
        endfunction

    endclass //funccov_norm

    class funccov_round;

        static  rand    bit [  GRSWIDTH-1:0] grs_i;
        static  rand    bit [   RMWIDTH-1:0] rm;
        static  rand    bit [  SM_WIDTH-1:0] unrounded_single;
        static  rand    bit [    MWIDTH-1:0] unrounded_double;
        static  rand    bit [    EWIDTH  :0] old_exp;
        static  randc   bit                  sign;
        static  randc   bit                  funct7_0;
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
            unrounded = funct7_0 ? unrounded_double : {unrounded_single, 29'd0};
            old_exp   = funct7_0 ? old_exp : $urandom_range(255);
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
            unrounded_rounded_buf = isOutput ? rounded : (funct7_0 ? unrounded_double : {unrounded_single, 29'd0});
            
            nr_cond         = grs_i == 0;
            zero_cond       = (exp_buf == 0) && (unrounded_rounded_buf == 0);
            of_cond         = ((funct7_0 && (exp_buf >= 2047)) || (!funct7_0 && (exp_buf >= 255)));
            nof_cond        = ((funct7_0 && (exp_buf < 2047)) || (!funct7_0 && (exp_buf < 255)));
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