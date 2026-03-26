import scoreboard_pkg::*;
package classify_score_pkg;

    class classify_score extends scoreboard;
        
        function new();
            super.new();
        endfunction //new()

        function void check(bit [4:0] ctrl, bit isCorrect);

            case (ctrl) inside
                0: begin
                    fps_test_count+= 1;
                    fps_error_count += !isCorrect; 
                end
                1: begin
                    fpd_test_count+= 1;
                    fpd_error_count += !isCorrect; 
                end
            endcase
            
        endfunction

    endclass //classify_score extends scoreboard
    
endpackage