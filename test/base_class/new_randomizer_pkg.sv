package new_randomizer_pkg;
    import param::*;

    class new_rand_class;
        
        typedef enum int { 
            FPA_NORM,  
            FPA_ZERO,  
            FPA_SUBNORM,  
            FPA_CORNER,  
            FPA_QNAN,  
            FPA_SNAN,  
            FPA_INF,
            LOOP_BACKA  
        } fpa_coverpoint_t;

        typedef enum int { 
            FPB_NORM,  
            FPB_ZERO,  
            FPB_SUBNORM,  
            FPB_CORNER,  
            FPB_QNAN,  
            FPB_SNAN,  
            FPB_INF,
            FPB_MAGEQUAL,  
            FPB_EQUAL,
            LOOP_BACKB 
        } fpb_coverpoint_t;

        typedef enum int { 
            INT_NORMxNORM,
            INT_NORMxZERO,
            INT_NORMxCORNER,
            INT_ZEROxNORM,
            INT_ZEROxZERO,
            INT_ZEROxCORNER,
            INT_CORNERxNORM,
            INT_CORNERxZERO,
            INT_CORNERxCORNER,
            INT_EQUAL,
            INT_MAGEQUAL            
        } int_coverpoint_t;

        // Variables for Generated Ctrl and Rounding Mode
        rand bit [ 4:0] ctrl;
             bit [ 2:0] rm;

        // Variables for the Generated Integer Inputs
             int        intA;
             int        intB;

        // Variables for the Generated Floating Point Inputs
             bit [10:0] expA;
             bit [10:0] expB;
             bit [10:0] expA_buf;
             bit [10:0] expB_buf;

             bit [51:0] mantA;
             bit [51:0] mantB;
             bit [51:0] mantA_buf;
             bit [51:0] mantB_buf;

             bit        signA;
             bit        signB;

             bit [63:0] op_a;
             bit [63:0] op_b;

        // ALWAYS INCREMENT THIS ON THE DERIVED CLASS
             int fpd_counter = 0;
             int fps_counter = 0;
             int int_counter = 0;

        // DEFAULT COVERPOINT
             fpa_coverpoint_t   fps_covpointA   = FPA_NORM;
             fpb_coverpoint_t   fps_covpointB   = FPB_NORM;
             fpa_coverpoint_t   fpd_covpointA   = FPA_NORM;
             fpb_coverpoint_t   fpd_covpointB   = FPB_NORM;
             int_coverpoint_t   int_covpoint    = INT_NORMxNORM;

        int fp_counter_div;
        int int_counter_div;

        // So no need to rely on the constraint solver for FP input generations
        function void fp_manual_randomize(bit isDouble = 1, 
                                          int fp_divisor = 63,
                                          fpa_coverpoint_t whichDoubleCovA = fpd_covpointA,
                                          fpb_coverpoint_t whichDoubleCovB = fpd_covpointB, 
                                          fpa_coverpoint_t whichSingleCovA = fps_covpointA,
                                          fpb_coverpoint_t whichSingleCovB = fps_covpointB);
            
            fp_counter_div = TESTNUM / fp_divisor;

            rm          = $urandom % 5;
            signA       = $urandom;
            signB       = $urandom;
            expA_buf    = $urandom;
            expB_buf    = $urandom;
            mantA_buf   = {2{$urandom}};
            mantB_buf   = {2{$urandom}};

            // FOR DOUBLE
            if (isDouble) begin
                case (whichDoubleCovA)
                    FPA_NORM: begin
                        expA_buf= expA_buf % {11{1'b1}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {52{1'b1}};
                    end
                    FPA_ZERO: begin
                        {expA, mantA} = 0;
                    end
                    FPA_SUBNORM: begin
                        expA  = 0;
                        mantA = (mantA_buf == 0) ? 1 : mantA_buf;
                    end
                    FPA_CORNER: begin
                        expA  = 11'b111_1111_1110;
                        mantA = {52{1'b1}};
                    end
                    FPA_QNAN: begin
                        expA  = {11{1'b1}};
                        mantA = {1'b1, 51'(mantA_buf)};
                    end
                    FPA_SNAN: begin
                        expA  = {11{1'b1}};
                        mantA = {1'b0, 51'(mantA_buf)};
                    end
                    FPA_INF: begin
                        expA  = {11{1'b1}};
                        mantA = {1'b0, 51'(0)};
                    end
                endcase

                case (whichDoubleCovB)
                    FPB_NORM: begin
                        expB_buf= expB_buf % {11{1'b1}};
                        expB  = expB_buf > 0 ? expB_buf : 1;
                        mantB = 52'(mantB_buf) % {52{1'b1}};
                    end
                    FPB_ZERO: begin
                        {expB, mantB} = 0;
                    end
                    FPB_SUBNORM: begin
                        expB  = 0;
                        mantB = (mantB_buf == 0) ? 1 : mantB_buf;
                    end
                    FPB_CORNER: begin
                        expB  = 11'b111_1111_1110;
                        mantB = {52{1'b1}};
                    end
                    FPB_QNAN: begin
                        expB  = {11{1'b1}};
                        mantB = {1'b1, 51'(mantB_buf)};
                    end
                    FPB_SNAN: begin
                        expB  = {11{1'b1}};
                        mantB = {1'b0, 51'(mantB_buf)};
                    end
                    FPB_INF: begin
                        expB  = {11{1'b1}};
                        mantB = {1'b0, 51'(0)};
                    end
                    FPB_MAGEQUAL: begin
                        expB  = expA;
                        mantB = mantA;
                    end
                    FPB_EQUAL: begin
                        signB = signA;
                        expB  = expA;
                        mantB = mantA;
                    end
                endcase

                op_a = {signA, expA, mantA};
                op_b = {signB, expB, mantB};

                // ENSURES ALL DOUBLE COVERPOINTS ARE COVERED
                if (fpd_counter % fp_counter_div == (fp_counter_div - 1)) begin
                    if (fpd_covpointB.next() != LOOP_BACKB) begin
                        $display("FPDCovPoint %d", fpd_covpointB);
                        fpd_covpointB = fpd_covpointB.next();
                    end
                    else begin
                        fpd_covpointB = FPB_NORM;
                        if (fpd_covpointA.next() != LOOP_BACKA) begin
                            fpd_covpointA = fpd_covpointA.next();
                        end
                        else begin
                            fpd_covpointA = FPA_NORM;
                        end
                    end
                end 
            end

            // FOR SINGLE
            else begin
                case (whichSingleCovA)
                    FPA_NORM: begin
                        expA_buf= expA_buf % {3'd0, {8{1'b1}}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {29'd0, {23{1'b1}}};
                    end
                    FPA_ZERO: begin
                        {expA, mantA} = 0;
                    end
                    FPA_SUBNORM: begin
                        expA  = 0;
                        mantA = (mantA_buf == 0) ? 1 : mantA_buf;
                    end
                    FPA_CORNER: begin
                        expA  = 11'b000_1111_1110;
                        mantA = {29'd0, {23{1'b1}}};
                    end
                    FPA_QNAN: begin
                        expA  = 11'b000_1111_1111;
                        mantA = {29'd0, {1'b1, 22'(mantA_buf)}};
                    end
                    FPA_SNAN: begin
                        expA  = 11'b000_1111_1111;
                        mantA = {29'd0, {1'b0, 22'(mantA_buf)}};
                    end
                    FPA_INF: begin
                        expA  = 11'b000_1111_1111;
                        mantA = {29'd0, {1'b0, 22'(0)}};
                    end
                endcase

                case (whichSingleCovB)
                    FPB_NORM: begin
                        expB_buf= expB_buf % {3'd0, {8{1'b1}}};
                        expB  = expB_buf > 0 ? expB_buf : 1;
                        mantB = 52'(mantB_buf) % {29'd0, {23{1'b1}}};
                    end
                    FPB_ZERO: begin
                        {expB, mantB} = 0;
                    end
                    FPB_SUBNORM: begin
                        expB  = 0;
                        mantB = (mantB_buf == 0) ? 1 : mantB_buf;
                    end
                    FPB_CORNER: begin
                        expB  = 11'b000_1111_1110;
                        mantB = {29'd0, {23{1'b1}}};
                    end
                    FPB_QNAN: begin
                        expB  = 11'b000_1111_1111;
                        mantB = {29'd0, {1'b1, 22'(mantB_buf)}};
                    end
                    FPB_SNAN: begin
                        expB  = 11'b000_1111_1111;
                        mantB = {29'd0, {1'b0, 22'(mantB_buf)}};
                    end
                    FPB_INF: begin
                        expB  = 11'b000_1111_1111;
                        mantB = {29'd0, {1'b0, 22'(0)}};
                    end
                    FPB_MAGEQUAL: begin
                        expB  = expA;
                        mantB = mantA;
                    end
                    FPB_EQUAL: begin
                        signB = signA;
                        expB  = expA;
                        mantB = mantA;
                    end
                endcase

                op_a = {signA, expA, mantA[22:0], 29'd0};
                op_b = {signB, expB, mantB[22:0], 29'd0};

                // ENSURES ALL SINGLE COVERPOINTS ARE COVERED
                if (fps_counter % fp_counter_div == (fp_counter_div - 1)) begin
                    if (fps_covpointB.next() != LOOP_BACKB) begin
                        $display("FPSCovPoint %d", fps_covpointB);
                        fps_covpointB = fps_covpointB.next();
                    end
                    else begin
                        fps_covpointB = FPB_NORM;
                        if (fps_covpointA.next() != LOOP_BACKA) begin
                            fps_covpointA = fps_covpointA.next();
                        end
                        else begin
                            fps_covpointA = FPA_NORM;
                        end
                    end
                end 

            end

        endfunction

        function void int_manual_randomize(int int_divisor = 11, int_coverpoint_t whichCoverpoint = int_covpoint);

            int_counter_div = TESTNUM / int_divisor;

            signA = $urandom;
            signB = $urandom;

            case (whichCoverpoint)
                INT_NORMxNORM: begin
                    intA = $random;
                    intA = (intA inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intA;  

                    intB = $random;
                    intB = (intB inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intB;  
                end 
                INT_NORMxZERO: begin
                    intA = $random;
                    intA = (intA inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intA;  

                    intB = 0;
                end
                INT_NORMxCORNER: begin
                    intA = $random;
                    intA = (intA inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intA;  
                
                    intB = signB ? SV_INT32_MIN : SV_INT32_MAX;
                end
                INT_ZEROxNORM: begin
                    intA = 0;

                    intB = $random;
                    intB = (intB inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intB;  
                end
                INT_ZEROxZERO: begin
                    intA = 0;
                    intB = 0;
                end
                INT_ZEROxCORNER: begin  
                    intA = 0;
                    intB = signB ? SV_INT32_MIN : SV_INT32_MAX;
                end
                INT_CORNERxNORM: begin
                    intA = signA ? SV_INT32_MIN : SV_INT32_MAX;

                    intB = $random;
                    intB = (intB inside {0, SV_INT32_MAX, SV_INT32_MIN}) ? 1 : intB;  
                end
                INT_CORNERxZERO: begin
                    intA = signA ? SV_INT32_MIN : SV_INT32_MAX;
                    intB = 0;
                end
                INT_CORNERxCORNER: begin
                    intA = signA ? SV_INT32_MIN : SV_INT32_MAX;
                    intB = signB ? SV_INT32_MIN : SV_INT32_MAX;
                end
                INT_EQUAL: begin
                    intA = $random;
                    intB = intA;
                end
                INT_MAGEQUAL: begin
                    intA = $urandom;
                    intB = intA;
                end 
            endcase
            
            op_a = {32'd0, intA};
            op_b = {32'd0, intB};

            if (int_counter % int_counter_div == (int_counter_div - 1)) begin
                $display("IntCovPoint %d", int_covpoint);
                int_covpoint = int_covpoint.next();
            end 

        endfunction

    endclass

endpackage
