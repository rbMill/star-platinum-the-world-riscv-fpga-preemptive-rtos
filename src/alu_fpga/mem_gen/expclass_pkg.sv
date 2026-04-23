import score_pkg::*;

package expclass_pkg;
    
    class expclass extends score;

        function void GetExpResult (input   bit [6:0] ctrl,
                                    input   int       int_opa, 
                                    input   int       int_opb,
                                    input   longint   ref_out,
                                    input   bit [4:0] ref_flags,
                                    output  longint   exp_result,
                                    output  bit [4:0] exp_flags,
                                    );
            
            case (ctrl) inside
                [0:21], 44      :   exp_result = {32'd0, GetIntExpected(int_opa, int_opb, ctrl)};
                [47:48], [68:69]:   exp_result = ref_out[31:0];
                        22      :   exp_result = {{32{1'b1}}, int_opa};
                default         :   exp_result = ref_out;
            endcase
            
            case (ctrl) inside
                [0:21], 44      :   exp_flags = 0;
                default         :   exp_flags = ref_flags;
            endcase

        endfunction

    endclass //score

endpackage