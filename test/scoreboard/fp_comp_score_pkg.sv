`ifdef VERILATOR
    `include "test/base_class/scoreboard_pkg.sv"
`endif

import scoreboard_pkg::*;
package fp_comp_score_pkg;

    class fp_comp_score extends scoreboard;
        
        function new();
            super.new();
        endfunction //new()

        function void check(bit [4:0] ctrl, bit isCorrect);

            case (ctrl) inside
                [0 :4]: begin
                    fps_test_count+= 1;
                    fps_error_count += !isCorrect; 
                end
                [8:12]: begin
                    fpd_test_count+= 1;
                    fpd_error_count += !isCorrect; 
                end
            endcase
            
        endfunction

    endclass //fp_comp_score extends scoreboard
    
endpackage