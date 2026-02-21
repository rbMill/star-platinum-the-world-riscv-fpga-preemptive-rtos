module fma_mulsign (
    input   logic       signa_i,
    input   logic       signb_i,
    input   logic [4:0] ctrl_i,
    output  logic       sign_o
);
    always_comb begin
        if (ctrl_i[4:2] == 3'b010) begin
            sign_o = signa_i;               // For Int Multiplication
        end
        else if ({ctrl_i[4:3], ctrl_i[1]} == 3'b101) begin
            sign_o = !signa_i ^ signb_i;    // For FNMAdd/Sub
        end
        else begin
            sign_o = signa_i ^ signb_i;     // FMAdd/Sub or FP Mul
        end
    end
endmodule