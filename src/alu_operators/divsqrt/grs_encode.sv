module grs_encode (
    input   logic       valid_grs_i,
    input   logic [1:0] remLT_i,        
    input   logic [1:0] remEQ_i,        
    output  logic [2:0] grs_o
);

    // remLT_i[0] obtained in state 3, remLT_i[1] in state 4 
    // remEQ_i[0] obtained in state 3, remEQ_i[1] in state 4 

    always_comb begin : GRS_OUTPUT
        grs_o[2] = valid_grs_i && ~remLT_i[0];
        grs_o[1] = valid_grs_i && ~remEQ_i[0] && ~remLT_i[1];
        grs_o[0] = valid_grs_i && ~remEQ_i[0] && ~remEQ_i[1];
    end

endmodule