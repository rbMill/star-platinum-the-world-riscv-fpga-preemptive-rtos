module fma_mulsign (
    input   logic       signa_i,
    input   logic       signb_i,
    input   logic [4:0] ctrl_i,
    output  logic       sign_o
);
    always_comb begin
        if (ctrl_i[3:0] == 4'b1010) begin
            sign_o = signa_i;               // For Int Mul High (S)(U)
        end
        else if (ctrl_i[3:0] == 4'b1011) begin
            sign_o = 0;                     // For Int Mul High (U)
        end
        else if ({ctrl_i[4:3], ctrl_i[1]} == 3'b101) begin
            sign_o = !signa_i ^ signb_i;    // For FNMAdd/Sub
        end
        else begin
            sign_o = signa_i ^ signb_i;     // For Int Mul, Int Mul High, and FMAdd/Sub
        end
    end
endmodule