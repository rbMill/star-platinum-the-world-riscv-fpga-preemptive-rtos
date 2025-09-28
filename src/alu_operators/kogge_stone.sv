module kogge_stone #(
    parameter DWIDTH = 32
) (
    input   logic [DWIDTH-1:0]  inA,
    input   logic [DWIDTH-1:0]  inB,
    output  logic [DWIDTH-1:0]  out
);
    
    logic [DWIDTH - 1 : 0] p0, g0;
    logic [DWIDTH - 1 : 0] p1, g1;
    logic [DWIDTH - 1 : 0] p2, g2;
    logic [DWIDTH - 1 : 0] p3, g3;
    logic [DWIDTH - 1 : 0] p4, g4;
    logic [DWIDTH - 1 : 0] p5, g5;

    // Preprocessing
    genvar i;
    generate
        for (i = 0 ; i < DWIDTH ; i++)begin
            assign out[i] = inA[i] ^ inB[i];     
            // assign g0[i] = inA[i] & inB[i];     
        end
    endgenerate

    // always_comb begin
    //     for (int i = 0 ; i < DWIDTH ; i++) begin
    //         out[i] = inA[i] ^ inB[i];
    //     end
    // end


    // // Stage 1
    // generate
    //     assign p1[0] = p0[0];
    //     assign g1[0] = g0[0];

    //     for (genvar i = 1 ; i < DWIDTH; i++) begin
    //         assign p1[i] = p0[i] & p0[i];
    //         assign g1[i] = (g0[i-1] & p0[i]) | g0[i];
    //     end
    // endgenerate

    // // Stage 2
    // generate
    //     for (genvar i = 0; i < 2 ; i++ ) begin
    //         assign p2[i] = p1[i];
    //         assign g2[i] = g1[i];
    //     end

    //     for (genvar i = 2 ; i < DWIDTH; i++) begin
    //         assign p2[i] = p1[i] & p1[i-2];
    //         assign g2[i] = (g1[i-2] & p1[i]) | g1[i];
    //     end
    // endgenerate

    // // Stage 3
    // generate
    //     // Buffer Element
    //     for (genvar i = 0; i < 4 ; i++ ) begin
    //         assign p3[i] = p2[i];
    //         assign g3[i] = g2[i];
    //     end

    //     // Processing Element
    //     for (genvar i = 4 ; i < DWIDTH; i++) begin
    //         assign p3[i] = p2[i] & p2[i-4];
    //         assign g3[i] = (g2[i-4] & p2[i]) | g2[i];
    //     end
    // endgenerate

    // // Stage 4
    // generate
    //     for (genvar i = 0; i < 8 ; i++) begin
    //         // Buffer Element
    //         assign p4[i] = p3[i];
    //         assign g4[i] = g3[i];
    //     end
    //     for (genvar i = 8 ; i < DWIDTH ; i++) begin
    //         // Processing Element
    //         assign p4[i] = p3[i] & p3[i-8];
    //         assign g4[i] = (g3[i-8] & p3[i]) | g3[i];
    //     end
    // endgenerate

    // // Stage 5
    // generate
    //     for (genvar i = 0; i < 16 ; i ++) begin
    //         // Buffer Element
    //         assign p5[i] = p4[i];
    //         assign g5[i] = g4[i];
    //     end
    //     for (genvar i = 16 ; i < DWIDTH ; i++) begin
    //         // Processing Element
    //         assign p5[i] = p4[i] & p4[i-16];
    //         assign g5[i] = (g4[i-16] & p4[i]) | g4[i];
    //     end
    // endgenerate

    // // Post-Processing
    // generate
    //     assign out[0] = g5[0];
    //     for (genvar i = 1; i < DWIDTH; i++ ) begin
    //         assign out[i] = p5[i] ^ g5[i-1];
    //     end
    // endgenerate

endmodule
