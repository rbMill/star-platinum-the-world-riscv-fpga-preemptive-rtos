
import cov_tracker_pkg::*;
package rand_pkg;
    
    class randomizer extends cov_tracker;

        bit [ 6:0] ctrl;
        bit [ 2:0] rm;
        bit [ 2:0] drm;

        real       fp_reala;
        real       fp_realb;
        real       fp_realc;

        longint    opa;
        longint    opb;
        longint    opc;  

        bit        targeted_cov;

        bit        NaNBoxOpA;
        bit        NaNBoxOpB;
        bit        NaNBoxOpC;

        function void manual_rand(input bit [6:0] ctrl, input bit isNaNBoxed = 1);

            rm  = 3'($urandom);

            if (rm == 3'b111) begin
                drm = $urandom % 3'b101;
            end
            else begin
                rm = rm % 3'b101;
            end

            if (~isNaNBoxed) begin
                NaNBoxOpA = 1'($urandom);
                NaNBoxOpB = 1'($urandom);
                NaNBoxOpC = 1'($urandom);
            end

            this.ctrl = ctrl;

            if (this.ctrl inside {[0:26]}) begin
                GetIntCovPoint();
                opa = IntRand(int_opa_covpoint);
                opb = IntRand(int_opb_covpoint);
            end
            else if (this.ctrl inside {[27:48]}) begin
                GetFPCovPoint();
                opa = FP32Rand(expa_covpoint, manta_covpoint, NaNBoxOpA);
                opb = FP32Rand(expb_covpoint, mantb_covpoint, NaNBoxOpB);
                opc = FP32Rand(expc_covpoint, mantc_covpoint, NaNBoxOpC);
            end
            else begin
                GetFPCovPoint();
                opa = FP64Rand(expa_covpoint, manta_covpoint);
                opb = FP64Rand(expb_covpoint, mantb_covpoint);
                opc = FP64Rand(expc_covpoint, mantc_covpoint);
            end

            TestCountInc();
            
        endfunction

        function longint IntRand(input int covpoint);
            return {32'd0, ( int_cov_start[covpoint] + ( $urandom % (int_cov_end[covpoint] - int_cov_start[covpoint] + 1) ) ) };
        endfunction

        function longint FP32Rand(input int exp_covpoint, input int mant_covpoint, input bit isNaNBoxed = 1);
            return {{32{isNaNBoxed}}, FPSignRand(), FP32ExpRand(exp_covpoint), FP32MantRand(mant_covpoint)};
        endfunction

        function longint FP64Rand(input int exp_covpoint, input int mant_covpoint);
            return {FPSignRand(), FP64ExpRand(exp_covpoint), FP64MantRand(mant_covpoint)};
        endfunction

        function bit FPSignRand();
            return 1'($urandom);
        endfunction

        function bit [7:0] FP32ExpRand(input int covpoint);
            return fp32_cov_exp_start[covpoint] + ( 8'($urandom) % (fp32_cov_exp_end[covpoint] - fp32_cov_exp_start[covpoint] + 1) );
        endfunction

        function bit [22:0] FP32MantRand(input int covpoint);
            return fp32_cov_mant_start[covpoint] + ( 23'($urandom) % (fp32_cov_mant_end[covpoint] - fp32_cov_mant_start[covpoint] + 1) );
        endfunction

        function bit [10:0] FP64ExpRand(input int covpoint);
            return fp64_cov_exp_start[covpoint] + ( 11'($urandom) % (fp64_cov_exp_end[covpoint] - fp64_cov_exp_start[covpoint] + 1) );
        endfunction

        function bit [51:0] FP64MantRand(input int covpoint);
            return fp64_cov_mant_start[covpoint] + ( 52'({2{$urandom}}) % (fp64_cov_mant_end[covpoint] - fp64_cov_mant_start[covpoint] + 1) );            
        endfunction

        function bit [51:0] GenerateDoubleAssertedBits(input bit number_of_bits = 0);     // Number of Bits + 1
            
            bit [51:0] buffer;
            int index_of_asserted_bits[2];
            
            for (int i = 0; i <= number_of_bits ; i++ ) begin
                index_of_asserted_bits[i] = $urandom % 52;
            end

            for (int i = 0; i <= 51; i++) begin
                buffer[i] = i inside {index_of_asserted_bits};
            end

            return buffer;

        endfunction

        function bit [22:0] GenerateSingleAssertedBits(input bit number_of_bits = 0);     // Number of Bits + 1
            
            bit [22:0] buffer;
            int index_of_asserted_bits[2];
            
            for (int i = 0; i <= number_of_bits ; i++ ) begin
                index_of_asserted_bits[i] = $urandom % 23;
            end

            for (int i = 0; i <= 22; i++) begin
                buffer[i] = i inside {index_of_asserted_bits};
            end

            return buffer;

        endfunction


    endclass //randomizer

endpackage