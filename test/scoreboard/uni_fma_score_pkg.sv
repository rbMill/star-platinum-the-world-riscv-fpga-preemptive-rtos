`ifdef VERILATOR
    `include "test/base_class/scoreboard_pkg.sv"
`endif

import scoreboard_pkg::*;
package uni_fma_score_pkg;

    class uni_fma_score extends scoreboard;
        
        function new();
            super.new();
        endfunction //new()

        function void check(bit [4:0] ctrl, bit isCorrect);

            case (ctrl) inside
                [ 0:11]: begin
                    int_test_count+= 1;
                    int_error_count += !isCorrect;
                end 
                [12:18]: begin
                    fps_test_count+= 1;
                    fps_error_count += !isCorrect; 
                end
                [19:25]: begin
                    fpd_test_count+= 1;
                    fpd_error_count += !isCorrect; 
                end
            endcase
            
        endfunction

    endclass //uni_fma_score extends scoreboard
    
endpackage