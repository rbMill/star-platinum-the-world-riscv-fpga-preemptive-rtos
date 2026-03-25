
module conv_rounder (  
    input   logic [31:0]  op_a_i,
    input   logic         sign_i,
    input   logic [51:0]  grs_i,
    input   logic [2:0]   rm_i,
    output  logic [31:0]  out_o,
    output  logic         nx_o
);

    /*
    000 RNE
    001 RTZ
    010 RDN
    011 RUP
    100 RMM
    */
    
    logic [2:0] grs;
    always_comb begin : GRS_PREPROCESS
        grs[2:1] = grs_i[51:50];
        grs[0] = |grs_i[49:0];
    end

    logic inc;
    always_comb begin : INCREMENT
        case (rm_i)
            3'd0: inc = (grs[2] & (|grs[1:0] | op_a_i[0]));
            3'd1: inc = 0;
            3'd2: inc = sign_i & |grs ;
            3'd3: inc = ~sign_i & |grs ;
            3'd4: inc = grs[2];
            default: inc = 0;
        endcase
    end

    always_comb begin : OUTPUT
        out_o = op_a_i + inc;
        nx_o = |grs;
    end
endmodule

