`ifdef VERILATOR
    `include "include/param.sv"
`endif 

import param::*;
package norm_cov;

    class funccov_norm;

        static  rand    bit [  GRSWIDTH-1:0] grs_i;
        static  rand    bit [  SM_WIDTH-1:0] unnormalized_single;
        static  rand    bit [    MWIDTH-1:0] unnormalized_double;
        static  rand    bit [    EWIDTH  :0] old_exp;
        static  randc   bit                  cin;
        static  randc   bit                  isDouble;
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

            if (isDouble) begin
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
                                                    logic isDouble = $urandom,  
                                                    logic [SM_WIDTH-1:0] unnormalized_single  = {FACTOR{$urandom}}, 
                                                    logic [  MWIDTH-1:0] unnormalized_double  = {FACTOR{$urandom}}, 
                                                    logic [   EWIDTH :0] old_exp        = $urandom_range(2**12-1),
                                                    logic [         2:0] grs_i = $urandom);
            this.grs_i      = grs_i;
            this.isDouble   = isDouble;
            this.old_exp    = old_exp;
            this.unnormalized_double = unnormalized_double;
            this.unnormalized_single = unnormalized_single;
            if (isDouble) begin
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

        function void sample(logic isDouble,logic [  EWIDTH  :0] old_exp, logic [FULL_WIDTH-1:0] unnormalized,
                                            logic [  EWIDTH-1:0] new_exp, logic [          51:0] normalized,
                                            logic [GRSWIDTH-1:0] grs_o);

            if ((isDouble && (old_exp inside {[1:2046]})) || (!isDouble && (old_exp inside {[1:254]}))) begin
                normal_i++;
            end
            if ((isDouble && (new_exp inside {[1:2046]})) || (!isDouble && (new_exp inside {[1:254]}))) begin
                normal_o++;
            end
            if (unnormalized[FULL_WIDTH-1]) begin
                with_cin++;
            end
            if ((isDouble && (old_exp >= 2047 )) || (!isDouble && (old_exp >= 255))) begin
                overflow_i++;
            end
            if ((isDouble && (new_exp >= 2047 )) || (!isDouble && (new_exp >= 255))) begin
                overflow_o++;
            end
            if (grs_i > 0) begin
                with_grs_i++;
            end
            if (grs_o > 0) begin
                with_grs_o++;
            end
            if (old_exp == 0) begin
                if (isDouble) begin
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
                if (isDouble) begin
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

endpackage