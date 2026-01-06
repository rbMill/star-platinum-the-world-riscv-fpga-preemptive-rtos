`ifdef VERILATOR
    `include "test/func_coverage/randomizer.sv"
    `include "include/param.sv"
`endif 

import randomizer_pkg::*;
import param::EPSILON;
package uni_addsub_pkg;
    
    class uni_addsub_cov extends randomizer;

        bit [63:0] op_a;
        bit [63:0] op_b;

        function new();
            super.new();
        endfunction

        function void post_randomize();
            while (ctrl inside {2, 3}) begin
                ctrl = $urandom;
            end

            `ifdef INT_ONLY
                while (!(ctrl inside {0,1})) begin
                    ctrl = $urandom % 2;
                end
            `elsif S_ONLY
                while (!(ctrl inside {4,5})) begin
                    ctrl = $urandom_range(4,5);
                end
            `elsif D_ONLY
                while (!(ctrl inside {6,7})) begin
                    ctrl = $urandom_range(6,7);
                end
            `endif

            `ifdef RNE_ONLY
                rm = 0;
            `endif

            if (rm > 4) begin
                rm   = $urandom_range(4);
            end

            if (ctrl inside {0, 1}) begin
                op_a = {32'd0, intA};
                op_b = {32'd0, intB};
            end
            else if (ctrl inside {4, 5}) begin
                s_expA = (s_expA == 255) ? $urandom_range(254) : s_expA;
                s_expB = (s_expB == 255) ? $urandom_range(254) : s_expB;
                op_a = {signA, 3'd0, s_expA, s_mantA, 29'd0};
                op_b = {signB, 3'd0, s_expB, s_mantB, 29'd0};
                singleA = $bitstoreal(op_a);
                singleB = $bitstoreal(op_b);
            end
            else begin
                d_expA = (d_expA == 2047) ? $urandom_range(2046) : d_expA;
                d_expB = (d_expB == 2047) ? $urandom_range(2046) : d_expB;
                op_a = {signA, d_expA, d_mantA};
                op_b = {signB, d_expB, d_mantB};
                doubleA = $bitstoreal(op_a);
                doubleB = $bitstoreal(op_b);
            end
        endfunction

        function void GetExpected();
            
            case (ctrl)
                0 : begin
                    int_o = {32'd0, 32'(intA + intB)};
                end 
                1 : begin
                    int_o = {32'd0, 32'(intA - intB)};
                end 
                4 : begin
                    single_o    = singleA + singleB;
                    single_bin  = $realtobits(single_o);
                    if (single_bin[62:52] >= 255) begin
                        single_o = ((-1.0)**(single_bin[63])) / 0.0;
                    end
                end
                5 : begin
                    single_o = singleA - singleB;
                    single_bin  = $realtobits(single_o);
                    if (single_bin[62:52] >= 255) begin
                        single_o = ((-1.0)**(single_bin[63])) / 0.0;
                    end
                end
                6 : begin
                    double_o = doubleA + doubleB;
                end
                7 : begin
                    double_o = doubleA - doubleB;
                end
            endcase
            
        endfunction

        function bit isEqual(input bit [63:0] dut_out);

            case (ctrl)
                0,1 : return dut_out == int_o; 
                4,5 : return real_compare($bitstoreal(dut_out), single_o);
                6,7 : return real_compare($bitstoreal(dut_out), double_o);
            endcase
            
        endfunction

        function bit real_compare(real val1, real val2, real tolerance = EPSILON);
            
            real diff = abs_diff(val1, val2);
            bit [63:0] nan_check = $realtobits(diff);
            if((nan_check[62:52] == 2047) && (nan_check[51:0] != 0)) begin
                // Checks for nan
                return 1;
            end
            
            return (diff <= tolerance);
        endfunction

        function real abs_diff(real val1, real val2);
            if (val1 > val2)
                return val1 - val2;
            else
                return val2 - val1;
        endfunction

    endclass //className

endpackage
