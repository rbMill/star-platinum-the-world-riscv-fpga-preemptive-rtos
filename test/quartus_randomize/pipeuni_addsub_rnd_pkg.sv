`ifdef VERILATOR
    `include "test/base_class/new_randomizer_pkg.sv"
    `include "include/param.sv"
    `include "include/typedefs.sv"
`endif 

package pipeuni_addsub_rnd_pkg;

import typedefs::*;
import new_randomizer_pkg::*;
import param::MIN_COVER;

    
    class pipeuni_addsub_rnd extends new_rand_class;

        constraint int_only {
            ctrl inside {0,1};
        }
        constraint s_only {
            ctrl inside {4,5};
        }
        constraint d_only {
            ctrl inside {6,7};
        }
        constraint all {
            !(ctrl inside {2, 3}); 
        }

        function new();
            super.new();
        endfunction

        function void random(int i);

            case (i)
                0:  ctrl = $urandom % 2; 
                1:  ctrl = ($urandom % 2) + 4; 
                2:  ctrl = ($urandom % 2) + 6; 
                3:  begin
                    do      ctrl = $urandom % 8;
                    while ((ctrl == 2) || (ctrl == 3));
                end
            endcase

            if ((ctrl == 6) || (ctrl == 7)) begin
                fp_manual_randomize((ctrl == 6) || (ctrl == 7));
                fpd_counter += 1; 
            end
            else if ((ctrl == 4) || (ctrl == 5)) begin
                fp_manual_randomize((ctrl == 6) || (ctrl == 7));
                fps_counter += 1; 
            end
            else begin
                int_counter += 1; 
                int_manual_randomize();
            end
            
        endfunction

    endclass //className

endpackage
