import params::*;

package cov_tracker_pkg;

    class cov_tracker;

        static int testcount;
        static int testnum;

        int int_opa_covpoint;
        int int_opb_covpoint;
        int prev_int_opb_covpoint;

        int fp_opa_counterto55;
        int fp_opb_counterto55;
        int fp_opc_counterto55;
        int prev_fp_opb_counterto55;
        int prev_fp_opc_counterto55;

        int expa_covpoint;
        int manta_covpoint;
        int expb_covpoint;
        int mantb_covpoint;
        int expc_covpoint;
        int mantc_covpoint;

        int covpoint_inc;

        function new();
            covpoint_inc = testnum/(((FP32_EXPA_CAT-1)*(FP32_MANTA_CAT-1))**3);
        endfunction //new()

        function void TestCountInc();
            testcount++;
        endfunction

        function void ResetCovPoint(input bit [1:0] rst);
            priority casez (rst)
                2'b11: begin
                    int_opa_covpoint        = 0;
                    int_opb_covpoint        = 0;
                    fp_opa_counterto55      = 0;
                    fp_opb_counterto55      = 0;
                    fp_opc_counterto55      = 0;
                    prev_fp_opb_counterto55 = 0;
                    prev_fp_opc_counterto55 = 0;
                end
                2'b1z: begin
                    fp_opa_counterto55      = 0;
                    fp_opb_counterto55      = 0;
                    fp_opc_counterto55      = 0;
                    prev_fp_opb_counterto55 = 0;
                    prev_fp_opc_counterto55 = 0;
                end
                2'bz1: begin
                    int_opa_covpoint    = 0;
                    int_opb_covpoint    = 0;
                end
            endcase
        endfunction

        function void GetIntCovPoint(input bit isAllRange = 0);
            
            // prev_int_opb_covpoint = int_opb_covpoint;

            // $display("OpA %2d   OpB %2d", int_opa_covpoint, int_opb_covpoint);

            if (isAllRange) begin
                int_opb_covpoint = INT_OPB_CAT - 1;
            end
            else if (int_opb_covpoint >= INT_OPB_CAT - 1) begin
                int_opb_covpoint = 0;
            end
            else begin
                int_opb_covpoint += ((testcount % int'(testnum/484)) == 0) & (testcount != 0);
            end

            if (isAllRange) begin
                int_opa_covpoint = INT_OPA_CAT - 1;
            end
            else if (testcount == testnum) begin
                int_opa_covpoint = 0;
            end
            else begin
                int_opa_covpoint += (int_opb_covpoint % (INT_OPB_CAT - 1) == 0) & (int_opb_covpoint != 0);
            end
            
        endfunction

        function void GetFPCovPoint(input bit isAllRange = 0);
            
            // $display("A %d  B %d  C %d", fp_opa_counterto55, fp_opb_counterto55, fp_opc_counterto55);

            GetFPEncodedCovPoint();
            Decode55(fp_opa_counterto55, expa_covpoint, manta_covpoint, isAllRange);
            Decode55(fp_opb_counterto55, expb_covpoint, mantb_covpoint, isAllRange);
            Decode55(fp_opc_counterto55, expc_covpoint, mantc_covpoint, isAllRange);

        endfunction

        function void GetFPEncodedCovPoint();
            
            // prev_fp_opc_counterto55 = fp_opc_counterto55;
            // prev_fp_opb_counterto55 = fp_opb_counterto55;

            if (fp_opc_counterto55 >= 56) begin
                fp_opc_counterto55 = 0;
            end
            else begin
                fp_opc_counterto55 += ((testcount % int'(testnum/175616)) == 0) & (testcount != 0);
            end

            if (fp_opb_counterto55 >= 56) begin
                fp_opb_counterto55 = 0;
            end
            else begin
                fp_opb_counterto55 += (fp_opc_counterto55 % 56 == 0) & (fp_opc_counterto55 != 0);
            end
            
            if (fp_opa_counterto55 >= 56) begin
                fp_opa_counterto55 = 0;
            end
            else begin
                fp_opa_counterto55 += (fp_opb_counterto55 % 56 == 0) & (fp_opb_counterto55 != 0);
            end

        endfunction

        function void Decode55 (input int in, output int exp_covpoint, output int mant_covpoint, input bit isAllRange = 0);
            if (isAllRange) begin
                exp_covpoint    = FP32_EXPA_CAT - 1;
                mant_covpoint   = FP32_MANTA_CAT - 1;
            end
            else begin                
                exp_covpoint    = in / (FP32_EXPA_CAT - 1);
                mant_covpoint   = in % (FP32_MANTA_CAT - 1);
            end
        endfunction

    endclass //cov_tracker
    
endpackage