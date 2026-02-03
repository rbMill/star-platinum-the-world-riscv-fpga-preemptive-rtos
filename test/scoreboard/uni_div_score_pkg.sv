`ifdef VERILATOR
    `include "test/base_class/scoreboard_pkg.sv"
`endif

import scoreboard_pkg::*;
package uni_div_score_pkg;

    class uni_div_score extends scoreboard;
        
        function new();
            super.new();
        endfunction //new()

        function void check(bit [2:0] ctrl, bit isCorrect);

            case (ctrl)
                0, 1, 2, 3: begin
                    int_test_count+= 1;
                    int_error_count += !isCorrect;
                end 
                4: begin
                    fps_test_count+= 1;
                    fps_error_count += !isCorrect; 
                end
                6: begin
                    fpd_test_count+= 1;
                    fpd_error_count += !isCorrect; 
                end
            endcase
            
        endfunction

    endclass //uni_addsub_score extends scoreboard
    
endpackage