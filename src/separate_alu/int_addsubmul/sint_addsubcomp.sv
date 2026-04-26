module sint_addsubcomp (
    input   logic [ 4:0] ctrl_i,
    input   logic [31:0] opa_i,
    input   logic [31:0] opb_i,
    output  logic [31:0] out_o
);

    logic [32:0] addsub_out;
    logic        sub_mode;

    always_comb begin : SUB_MODE
        sub_mode = ctrl_i != 5'd0;
    end

    addsub #(33) addsub (
        .mode_i (sub_mode),
        .out    (addsub_out),
        .*
    );

    /*********************************************************
                    START OF COMPARISON LOGIC
    *********************************************************/

    logic altb, aeqb, isSignedComp;

    assign isSignedComp  = ~(&ctrl_i[4:3] && ctrl_i[0]); 

    always_comb begin
        altb         = (!isSignedComp && addsub_out[32]) || (opa_i[31] && addsub_out[32]) ||
                       (!opb_i[31] && addsub_out[32]) || (isSignedComp && opa_i[31] && !opb_i[31]);  // K-MAP was used
        aeqb         = ~|addsub_out;
    end

    logic int_comp_result;
    always_comb begin
        case (ctrl_i[2:0])
            0, 1: int_comp_result =  altb; 
            2, 3: int_comp_result = ~altb; 
            4   : int_comp_result =  aeqb;
            5   : int_comp_result = ~aeqb;
            default: int_comp_result = 0;
        endcase
    end

    /*********************************************************
                     END OF COMPARISON LOGIC
    *********************************************************/

    always_comb begin : OUTPUT
        if (&ctrl_i[4:3]) begin
            out_o = {31'd0, int_comp_result};
        end
        else begin
            out_o = addsub_out;
        end
    end

endmodule