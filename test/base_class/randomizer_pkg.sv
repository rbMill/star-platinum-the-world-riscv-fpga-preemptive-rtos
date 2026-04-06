package randomizer_pkg;
    import param::*;
    
    class rand_class;

        typedef enum int { 
            FP_NORMxNORM,
            FP_NORMxZERO,
            FP_NORMxSUBNORM,
            FP_NORMxCORNER,
            FP_ZEROxNORM,
            FP_ZEROxZERO,
            FP_ZEROxSUBNORM,
            FP_ZEROxCORNER,
            FP_SUBNORMxNORM,
            FP_SUBNORMxZERO,
            FP_SUBNORMxSUBNORM,
            FP_SUBNORMxCORNER,
            FP_CORNERxNORM,
            FP_CORNERxZERO,
            FP_CORNERxSUBNORM,
            FP_CORNERxCORNER,
            FP_MAGEQUAL,
            FP_EQUAL,
            FP_UNDERFLOW    
        } fp_coverpoint_t;

        typedef enum int { 
            INT_NORMxNORM,
            INT_NORMxZERO,
            INT_NORMxCORNER,
            INT_ZEROxNORM,
            INT_ZEROxZERO,
            INT_ZEROxCORNER,
            INT_CORNERxNORM,
            INT_CORNERxZERO,
            INT_CORNERxCORNER            
        } int_coverpoint_t;

        // Variables for Generated Ctrl and Rounding Mode
        rand bit [ 2:0] ctrl;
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
             fp_coverpoint_t    fps_covpoint  = FP_NORMxNORM;
             fp_coverpoint_t    fpd_covpoint  = FP_NORMxNORM;
             int_coverpoint_t   int_covpoint = INT_NORMxNORM;

        localparam int fp_counter_div = TESTNUM / 19;
        localparam int int_counter_div = TESTNUM / 9;

        // So no need to rely on the constraint solver for FP input generations
        function void fp_manual_randomize(bit isDouble = 1, fp_coverpoint_t whichDoubleCov = fpd_covpoint, 
                                                            fp_coverpoint_t whichSingleCov = fps_covpoint);
            
            rm          = $urandom % 5;
            signA       = $urandom;
            signB       = $urandom;
            expA_buf    = $urandom;
            expB_buf    = $urandom;
            mantA_buf   = {2{$urandom}};
            mantB_buf   = {2{$urandom}};

            // FOR DOUBLE
            if (isDouble) begin
                case (whichDoubleCov)
                    FP_NORMxNORM: begin
                        expA_buf= expA_buf % {11{1'b1}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {52{1'b1}};

                        expB_buf= expB_buf % {11{1'b1}};
                        expB  = expB_buf > 0 ? expB_buf : 1;
                        mantB = 52'(mantB_buf) % {52{1'b1}};
                    end
                    FP_NORMxZERO: begin
                        expA_buf= expA_buf % {11{1'b1}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {52{1'b1}};

                        {expB, mantB} = 0;
                    end
                    FP_NORMxSUBNORM: begin
                        expA_buf= expA_buf % {11{1'b1}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {52{1'b1}};

                        expB  = 0;
                        mantB = (mantB_buf == 0) ? 1 : mantB_buf;
                    end
                    FP_NORMxCORNER: begin
                        expA_buf= expA_buf % {11{1'b1}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {52{1'b1}};

                        expB  = 11'b111_1111_1110;
                        mantB = {52{1'b1}};
                    end
                    FP_ZEROxNORM: begin
                        {expA, mantA} = 0;

                        expB_buf= expB_buf % {11{1'b1}};
                        expB  = expB_buf > 0 ? expB_buf : 1;
                        mantB = 52'(mantB_buf) % {52{1'b1}};
                    end
                    FP_ZEROxZERO: begin
                        {expA, mantA} = 0;
                        {expB, mantB} = 0;
                    end
                    FP_ZEROxSUBNORM: begin
                        {expA, mantA} = 0;

                        expB  = 0;
                        mantB = (mantB_buf == 0) ? 1 : mantB_buf;
                    end
                    FP_ZEROxCORNER: begin
                        {expA, mantA} = 0;

                        expB  = 11'b111_1111_1110;
                        mantB = {52{1'b1}};
                    end
                    FP_SUBNORMxNORM: begin
                        expA  = 0;
                        mantA = (mantA_buf == 0) ? 1 : mantA_buf;

                        expB_buf= expB_buf % {11{1'b1}};
                        expB  = expB_buf > 0 ? expB_buf : 1;
                        mantB = 52'(mantB_buf) % {52{1'b1}};
                    end
                    FP_SUBNORMxZERO: begin
                        expA  = 0;
                        mantA = (mantA_buf == 0) ? 1 : mantA_buf;

                        mantA = (mantA == 0) ? 1 : mantA;
                        {expB, mantB} = 0;
                    end
                    FP_SUBNORMxSUBNORM: begin
                        expA  = 0;
                        mantA = (mantA_buf == 0) ? 1 : mantA_buf;

                        expB  = 0;
                        mantB = (mantB_buf == 0) ? 1 : mantB_buf;
                    end
                    FP_SUBNORMxCORNER: begin
                        expA  = 0;
                        mantA = (mantA_buf == 0) ? 1 : mantA_buf;

                        expB  = 11'b111_1111_1110;
                        mantB = {52{1'b1}};
                    end
                    FP_CORNERxNORM: begin
                        expA  = 11'b111_1111_1110;
                        mantA = {52{1'b1}};

                        expB_buf= expB_buf % {11{1'b1}};
                        expB  = expB_buf > 0 ? expB_buf : 1;
                        mantB = 52'(mantB_buf) % {52{1'b1}};
                    end
                    FP_CORNERxZERO: begin
                        expA  = 11'b111_1111_1110;
                        mantA = {52{1'b1}};

                        {expB, mantB} = 0;
                    end
                    FP_CORNERxSUBNORM: begin
                        expA  = 11'b111_1111_1110;
                        mantA = {52{1'b1}};

                        expB  = 0;
                        mantB = (mantB_buf == 0) ? 1 : mantB_buf;
                    end
                    FP_CORNERxCORNER: begin
                        expA  = 11'b111_1111_1110;
                        mantA = {52{1'b1}};

                        expB  = 11'b111_1111_1110;
                        mantB = {52{1'b1}};
                    end
                    FP_MAGEQUAL: begin
                        expA_buf= expA_buf % {11{1'b1}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {52{1'b1}};

                        expB  = expA;
                        mantB = mantA;
                    end
                    FP_EQUAL: begin
                        expA_buf= expA_buf % {11{1'b1}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {52{1'b1}};

                        signB   = signA;
                        expB  = expA;
                        mantB = mantA;
                    end
                    FP_UNDERFLOW: begin
                        expA_buf = 0;
                        // expA_buf= expA_buf % {11{1'b1}};
                        // expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {52{1'b1}};

                        expB  = expA;
                        mantB = mantA + 1;
                    end
                endcase

                op_a = {signA, expA, mantA};
                op_b = {signB, expB, mantB};

                // ENSURES ALL SINGLE COVERPOINTS ARE COVERED
                if (fpd_counter % fp_counter_div == (fp_counter_div - 1)) begin
                    fpd_covpoint = fpd_covpoint.next();
                end 

            end

            // FOR SINGLE
            else begin
                case (whichSingleCov)
                    FP_NORMxNORM: begin
                        expA_buf= expA_buf % {3'd0, {8{1'b1}}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {29'd0, {23{1'b1}}};

                        expB_buf= expB_buf % {3'd0, {8{1'b1}}};
                        expB  = expB_buf > 0 ? expB_buf : 1;
                        mantB = 52'(mantB_buf) % {29'd0, {23{1'b1}}};
                    end
                    FP_NORMxZERO: begin
                        expA_buf= expA_buf % {3'd0, {8{1'b1}}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {29'd0, {23{1'b1}}};

                        {expB, mantB} = 0;
                    end
                    FP_NORMxSUBNORM: begin
                        expA_buf= expA_buf % {3'd0, {8{1'b1}}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {29'd0, {23{1'b1}}};

                        expB  = 0;
                        mantB = (mantB_buf == 0) ? 1 : mantB_buf;
                    end
                    FP_NORMxCORNER: begin
                        expA_buf= expA_buf % {3'd0, {8{1'b1}}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {29'd0, {23{1'b1}}};

                        expB  = 11'b000_1111_1110;
                        mantB = {29'd0, {23{1'b1}}};
                    end
                    FP_ZEROxNORM: begin
                        {expA, mantA} = 0;

                        expB_buf= expB_buf % {3'd0, {8{1'b1}}};
                        expB  = expB_buf > 0 ? expB_buf : 1;
                        mantB = 52'(mantB_buf) % {29'd0, {23{1'b1}}};
                    end
                    FP_ZEROxZERO: begin
                        {expA, mantA} = 0;
                        {expB, mantB} = 0;
                    end
                    FP_ZEROxSUBNORM: begin
                        {expA, mantA} = 0;

                        expB  = 0;
                        mantB = (mantB_buf == 0) ? 1 : mantB_buf;
                    end
                    FP_ZEROxCORNER: begin
                        {expA, mantA} = 0;

                        expB  = 11'b000_1111_1110;
                        mantB = {29'd0, {23{1'b1}}};
                    end
                    FP_SUBNORMxNORM: begin
                        expA  = 0;
                        mantA = (mantA_buf == 0) ? 1 : mantA_buf;

                        expB_buf= expB_buf % {3'd0, {8{1'b1}}};
                        expB  = expB_buf > 0 ? expB_buf : 1;
                        mantB = 52'(mantB_buf) % {29'd0, {23{1'b1}}};
                    end
                    FP_SUBNORMxZERO: begin
                        expA  = 0;
                        mantA = (mantA_buf == 0) ? 1 : mantA_buf;

                        mantA = (mantA == 0) ? 1 : mantA;
                        {expB, mantB} = 0;
                    end
                    FP_SUBNORMxSUBNORM: begin
                        expA  = 0;
                        mantA = (mantA_buf == 0) ? 1 : mantA_buf;

                        expB  = 0;
                        mantB = (mantB_buf == 0) ? 1 : mantB_buf;
                    end
                    FP_SUBNORMxCORNER: begin
                        expA  = 0;
                        mantA = (mantA_buf == 0) ? 1 : mantA_buf;

                        expB  = 11'b000_1111_1110;
                        mantB = {29'd0, {23{1'b1}}};
                    end
                    FP_CORNERxNORM: begin
                        expA  = 11'b000_1111_1110;
                        mantA = {29'd0, {23{1'b1}}};

                        expB_buf= expB_buf % {3'd0, {8{1'b1}}};
                        expB  = expB_buf > 0 ? expB_buf : 1;
                        mantB = 52'(mantB_buf) % {29'd0, {23{1'b1}}};
                    end
                    FP_CORNERxZERO: begin
                        expA  = 11'b000_1111_1110;
                        mantA = {29'd0, {23{1'b1}}};

                        {expB, mantB} = 0;
                    end
                    FP_CORNERxSUBNORM: begin
                        expA  = 11'b000_1111_1110;
                        mantA = {29'd0, {23{1'b1}}};

                        expB  = 0;
                        mantB = (mantB_buf == 0) ? 1 : mantB_buf;
                    end
                    FP_CORNERxCORNER: begin
                        expA  = 11'b000_1111_1110;
                        mantA = {29'd0, {23{1'b1}}};

                        expB  = 11'b000_1111_1110;
                        mantB = {29'd0, {23{1'b1}}};
                    end
                    FP_MAGEQUAL: begin
                        expA_buf= expA_buf % {3'd0, {8{1'b1}}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {29'd0, {23{1'b1}}};

                        expB  = expA;
                        mantB = mantA;
                    end
                    FP_EQUAL: begin
                        expA_buf= expA_buf % {3'd0, {8{1'b1}}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {29'd0, {23{1'b1}}};

                        signB   = signA;
                        expB  = expA;
                        mantB = mantA;
                    end
                    FP_UNDERFLOW: begin
                        expA_buf= expA_buf % {3'd0, {8{1'b1}}};
                        expA  = expA_buf > 0 ? expA_buf : 1;
                        mantA = 52'(mantA_buf) % {29'd0, {23{1'b1}}};

                        expB  = expA;
                        mantB = mantA + 1;
                    end
                endcase

                op_a = {signA, expA, mantA[22:0], 29'd0};
                op_b = {signB, expB, mantB[22:0], 29'd0};


                // ENSURES ALL SINGLE COVERPOINTS ARE COVERED
                if (fps_counter % fp_counter_div == (fp_counter_div - 1)) begin
                    fps_covpoint = fps_covpoint.next();
                end 

            end

        endfunction

        function void int_manual_randomize(int_coverpoint_t whichCoverpoint = int_covpoint);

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
            endcase
            
            op_a = {32'd0, intA};
            op_b = {32'd0, intB};

            if (int_counter % int_counter_div == (int_counter_div - 1)) begin
                int_covpoint = int_covpoint.next();
            end 

        endfunction

    endclass

endpackage
