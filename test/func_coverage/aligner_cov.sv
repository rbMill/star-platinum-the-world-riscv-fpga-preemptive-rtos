`include "include/param.sv"
`include "include/typedefs.sv"

import param::*;
import typedefs::*;
package aligner_pkg;
    
    /*
    
        FUNCTIONAL COVERAGE
        DOUBLE
        1.  ExpA >= ExpB
        1a  Exp_Diff inside [        0]
        1b. Exp_Diff inside [   1: 500]
        1c. Exp_Diff inside [ 501:1000]
        1d. Exp_Diff inside [1001:1500]
        1e. Exp_Diff inside [1501:2000]
        1f. Exp_Diff inside [2001:2045]
        1g. Exp_Diff inside [     2046]

        2. ExpA < ExpB
        2a  Exp_Diff inside [        0]
        2b. Exp_Diff inside [   1: 500]
        2c. Exp_Diff inside [ 501:1000]
        2d. Exp_Diff inside [1001:1500]
        2e. Exp_Diff inside [1501:2000]
        2f. Exp_Diff inside [2001:2045]
        2g. Exp_Diff inside [     2046]

        SINGLE
        1.  ExpA >= ExpB
        1a  Exp_Diff inside [      0]
        1b. Exp_Diff inside [  1: 50]
        1c. Exp_Diff inside [ 51:100]
        1d. Exp_Diff inside [101:150]
        1e. Exp_Diff inside [151:200]
        1f. Exp_Diff inside [201:253]
        1g. Exp_Diff inside [    254]

        2. ExpA <= ExpB
        2a  Exp_Diff inside [      0]
        2b. Exp_Diff inside [  1: 50]
        2c. Exp_Diff inside [ 51:100]
        2d. Exp_Diff inside [101:150]
        2e. Exp_Diff inside [151:200]
        2f. Exp_Diff inside [201:253]
        2g. Exp_Diff inside [    254]

    */

    class aligner_cov;

        localparam BINS = 5;
        localparam D_BINRANGE = int'($ceil(2045/BINS));
        localparam S_BINRANGE = int'($ceil(253/BINS));

        rand bit [MWIDTH:0] mant_a;
        rand bit [MWIDTH:0] mant_b;
        rand bit [    10:0] exp_a;
        rand bit [    10:0] exp_b;
        rand bit            isDouble;

             int            rand_count;        

             bit gteq_cond;

        icov_array_t cov_array;

        function void post_randomize();

            if(rand_count inside {[0:1000]}) begin
                customInput( , 0, (isDouble ? 2046 : 254));
            end
            else if(rand_count inside {[1001:2000]}) begin
                customInput( , (isDouble ? 2046 : 254), 0);
            end
            else begin
                customInput();
            end

            mant_a[MWIDTH] = |exp_a;
            mant_b[MWIDTH] = |exp_b;

            if(!isDouble) begin
                mant_a[0 +: 29] = 0;
                mant_b[0 +: 29] = 0;
            end

            rand_count++;
            rand_count = rand_count % TESTNUM;
        endfunction

        function new();
            for (int i = 0; i < 2; i++) begin
                for (int j = 0; j < 2; j++) begin
                    for (int k = 0; k <= BINS; k++) begin
                        if((j == 0) && (k == 0)) begin
                            cov_array[i][j][k] = MIN_COVER; 
                        end
                        else begin
                            cov_array[i][j][k] = 0; 
                        end
                    end
                end
            end
        endfunction //new()

        function void customInput(  bit cstm_isDouble = $urandom, 
                                    bit [10:0] cstm_expa = (!cstm_isDouble ? $urandom_range(254) : $urandom), 
                                    bit [10:0] cstm_expb = (!cstm_isDouble ? $urandom_range(254) : $urandom));
            isDouble    = cstm_isDouble;
            exp_a       = cstm_expa;
            exp_b       = cstm_expb;   
        endfunction

        function void sample();
            
            gteq_cond = (exp_a >= exp_b);
            
            cov_array[isDouble][gteq_cond][0]       += (abs_diff(exp_a, exp_b) == 0);
            cov_array[isDouble][gteq_cond][BINS]    += (isDouble && (abs_diff(exp_a, exp_b) == 2046)) || (!isDouble && (abs_diff(exp_a, exp_b) == 254));
            for(int k = 1; k < BINS; k++)begin
                cov_array[isDouble][gteq_cond][k]  += ( isDouble && (abs_diff(exp_a, exp_b) inside {[D_BINRANGE*(k-1)+1 : D_BINRANGE*k]})) ||
                                                      (!isDouble && (abs_diff(exp_a, exp_b) inside {[S_BINRANGE*(k-1)+1 : S_BINRANGE*k]}));
            end
           
        endfunction

        function bit isCovered(int min_cover = MIN_COVER);
            
            iass_array_t        ass_array_buf;
            icategory_array_t   category_array_buf;
            int                 zerocov_count;
            foreach(cov_array[i]) begin
                category_array_buf = cov_array[i];
                foreach(category_array_buf[j]) begin
                    ass_array_buf = category_array_buf[j];
                    foreach (ass_array_buf[k]) begin
                        if (ass_array_buf[k] < min_cover) zerocov_count++;
                    end
                end
            end
            
            return zerocov_count != 0;

        endfunction

        function void print_cover();
            
            int file = $fopen("coverage_report/aligner_cov.txt");

            iass_array_t        ass_array_buf;
            icategory_array_t   category_array_buf;
            int                 zerocov_count;
            foreach(cov_array[i]) begin
                
                category_array_buf = cov_array[i];
                if (i) $fdisplay(file, "\nCOVERAGE: DOUBLE");
                else   $fdisplay(file, "COVERAGE: SINGLE");

                foreach(category_array_buf[j]) begin
                    ass_array_buf = category_array_buf[j];

                    if (j) $fdisplay(file, "ExpA >= ExpB");
                    else   $fdisplay(file, "ExpA  < ExpB");

                    foreach (ass_array_buf[k]) begin
                        $fdisplay(file, "Bin %1d -> Count = %d", k, ass_array_buf[k]);
                    end
                end
            end

            $fclose(file);
            
        endfunction

        function void GetExpected(  output bit [EFF_WIDTH:0] x_manta,
                                    output bit [EFF_WIDTH:0] x_mantb,
                                    output bit [10:0] x_expa, 
                                    output bit [10:0] x_expb);
            
            bit [EFF_WIDTH:0] mant2shift;

            if (exp_a == exp_b) begin
                x_manta = {mant_a, 3'd0};
                x_mantb = {mant_b, 3'd0};
                x_expa  = exp_a;
                x_expb  = exp_b;
            end

            else if (exp_a > exp_b) begin
                x_expa  = exp_a;
                x_expb  = exp_a;
                if (isDouble) begin
                    x_manta                 = {mant_a, 3'd0};
                    x_mantb[EFF_WIDTH:1]    = {mant_b, 2'd0} >> (abs_diff(exp_a, exp_b));
                    mant2shift              = {mant_b, 3'd0};
                    x_mantb[0]  = 0;
                    for (int i = 0; i < abs_diff(exp_a, exp_b); i++) begin
                        mant2shift  = mant2shift >> 1;
                        x_mantb[0]  = mant2shift[0] ? 1 : x_mantb[0];
                    end
                end
                else begin
                    x_manta                 = {mant_a, 3'd0};
                    x_mantb                 = 0;
                    x_mantb[EFF_WIDTH -:26] = mant_b[MWIDTH -:26] >> (abs_diff(exp_a, exp_b));
                    mant2shift              = mant_b[MWIDTH -:27];
                    x_mantb[29]  = 0;
                    for (int i = 0; i < abs_diff(exp_a, exp_b); i++) begin
                        mant2shift  = mant2shift >> 1;
                        x_mantb[29]  = mant2shift[0] ? 1 : x_mantb[29];
                    end
                end


            end

            else begin
                x_expa  = exp_b;
                x_expb  = exp_b;
                if (isDouble) begin
                    x_mantb                 = {mant_b, 3'd0};
                    x_manta[EFF_WIDTH:1]    = {mant_a, 2'd0} >> (abs_diff(exp_a, exp_b));
                    mant2shift              = {mant_a, 3'd0};
                    x_manta[0]  = 0;
                    for (int i = 0; i < abs_diff(exp_a, exp_b); i++) begin
                        mant2shift  = mant2shift >> 1;
                        x_manta[0]  = mant2shift[0] ? 1 : x_manta[0];
                    end
                end
                else begin
                    x_mantb                 = {mant_b, 3'd0};
                    x_manta                 = 0;
                    x_manta[EFF_WIDTH -:26] = mant_a[MWIDTH -:26] >> (abs_diff(exp_a, exp_b));
                    mant2shift              = mant_a[MWIDTH -:27];
                    x_manta[29]  = 0;
                    for (int i = 0; i < abs_diff(exp_a, exp_b); i++) begin
                        mant2shift  = mant2shift >> 1;
                        x_manta[29]  = mant2shift[0] ? 1 : x_manta[29];
                    end
                end

            end

        endfunction

        function bit [10:0] abs_diff(bit [10:0] exp_a, bit [10:0] exp_b);
            if (exp_a > exp_b)
                return exp_a - exp_b;
            else
                return exp_b - exp_a;
        endfunction

    endclass //aligner_cov


endpackage
