package randclass_pkg;
    
    class randclass;
        
        randc   bit [6:0]   ctrl;
        rand    bit [2:0]   rm;
        rand    bit [2:0]   drm;
        randc   bit [3:0]   nanbox;

                longint     opa;
                longint     opb;
                longint     opc;
        
        constraint ctrl_cnstr {
            ctrl < 70;
        }

        constraint rm_cnstr {
            rm inside {[0:4], 7};
        }

        constraint drm_cnstr {
            drm < 5;
        }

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

    endclass //randclass

endpackage