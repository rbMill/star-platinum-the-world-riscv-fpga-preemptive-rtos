package randclass_pkg;
    
    class randclass;
        
        `ifdef VERILATOR
            randc   bit [6:0]   ctrl;
            rand    bit [2:0]   rm;
            rand    bit [2:0]   drm;
            randc   bit [3:0]   nanbox;
        `else
            bit [6:0]   ctrl;
            bit [2:0]   rm;
            bit [2:0]   drm;
            bit [3:0]   nanbox;
        `endif

                longint     opa;
                longint     opb;
                longint     opc;
        
        `ifdef VERILATOR
            constraint ctrl_cnstr {
                ctrl < 70;
            }

            constraint rm_cnstr {
                rm inside {[0:4], 7};
            }

            constraint drm_cnstr {
                drm < 5;
            }
        `endif

        `ifdef VERILATOR

            function void post_randomize();
                
                if ( ctrl < 27 ) begin
                    opa = $random;
                    opb = $random;
                    opc = $random;
                end
                else if ( ctrl inside {[27:48]} ) begin
                    opa = {{32{nanbox != 0}}, $urandom};
                    opb = {{32{nanbox != 0}}, $urandom};
                    opc = {{32{nanbox != 0}}, $urandom};
                end
                else begin
                    opa = {2{$urandom}};
                    opb = {2{$urandom}};
                    opc = {2{$urandom}};
                end
                
            endfunction

        `else

            function void manual_randomize();
                
                ctrl = $urandom % 70;
                do begin
                    rm = $urandom % 8;
                end
                while ( !(rm inside {[0:4], 7}) );

                drm = $urandom % 5;
                nanbox = $urandom % 16;

                if ( ctrl < 27 ) begin
                    opa = $random;
                    opb = $random;
                    opc = $random;
                end
                else if ( ctrl inside {[27:48]} ) begin
                    opa = {{32{nanbox != 0}}, $urandom};
                    opb = {{32{nanbox != 0}}, $urandom};
                    opc = {{32{nanbox != 0}}, $urandom};
                end
                else begin
                    opa = {2{$urandom}};
                    opb = {2{$urandom}};
                    opc = {2{$urandom}};
                end
                
            endfunction

        `endif

    endclass //randclass

endpackage