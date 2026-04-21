`timescale 1ns/100ps
/*
    Leading Zero Counter
    Based on the Paper: https://doi.org/10.22214/ijraset.2025.68534

    Output: {v, z} where v is the overflow and z is the normal count
        If the number is all 0's, the output will be {{DWIDTH{1'b1}}, 1'b0}
            example: 0000 0000 ===> Output = 1110
        Otherwise, the output wil be the normal count of leading 0's {1'b0, count}
            example: 0000 1000 ===> Output = 0100 or 4
            example: 1000 0000 ===> Output = 0000 or 0
*/

// Needed to change the name from lzc to leadzero since the reference model has lzc module already
module leadzero #(
    parameter  DWIDTH = 32, 
    parameter EXACT_BASE2 = 2**$clog2(DWIDTH),
    parameter DIFF_FROM_BASE2 = 2**$clog2(DWIDTH) - DWIDTH
)(
    input   logic [      DWIDTH-1:0] in,
    output  logic [$clog2(DWIDTH):0] out
);

    /*verilator tracing_off*/

    logic [EXACT_BASE2-1:0] base_2_input;
    logic [EXACT_BASE2-1:0] z [$clog2(DWIDTH)-1:0];
    logic [EXACT_BASE2-1:0] v [$clog2(DWIDTH)-1:0];

    // Pre-Processing
    always_comb begin
        base_2_input = {in, {DIFF_FROM_BASE2{1'b0}}};
    end

    /*
        THIS IFDEF IS NEEDED SINCE GENERATE BLOCK IS AREA-INEFFICIENT IN QUARTUS
        BUT THIS IS NEEDED IN QUESTA SIM AS FOR LOOP INSIDE ALWAYS_COMB RESULTS IN
        UNKNOWN X STATE
    */

    `ifdef VSIM
        // 2-Bit Leading Zero Counter
        genvar h;
        generate
            for (h = 0; h < (EXACT_BASE2 >> 1) ; h++) begin : FOR_LOOP1
                assign z[0][h] = ~base_2_input[2*h+1] && base_2_input[2*h];
                assign v[0][h] = ~|base_2_input[2*h +: 2];
            end
        endgenerate

        // Higher Bit Leading Zero Counter
        genvar i, j, k;
        generate
            for (i = 1; i < $clog2(DWIDTH) ; i++) begin : FOR_LOOP2    
                for (j = 0;  j < (EXACT_BASE2 >> (i+1)); j++) begin : FOR_LOOP3
                    
                    for (k = 0 ; k < i; k++) begin : FOR_LOOP4
                        assign z[i][(i+1)*j+k] = (z[i-1][(2*i)*j+k] && v[i-1][2*j+1]) || (z[i-1][(2*i)*j+(i+k)] && ~v[i-1][2*j+1]);
                    end

                    assign z[i][(i+1)*j+i] =v[i-1][2*j+1];
                    assign v[i][j]         = &v[i-1][2*j +: 2];        

                end
            end
        endgenerate

    `else
        // 2-Bit Leading Zero Counter
        // always_comb begin
        // end

        always_comb begin
            
            for (int i = 0; i < (EXACT_BASE2 >> 1) ; i++) begin
                z[0][i] = ~base_2_input[2*i+1] && base_2_input[2*i];
                v[0][i] = ~|base_2_input[2*i +: 2];
            end

            for (int i = 1; i < $clog2(DWIDTH) ; i++) begin             
                for (int j = 0;  j < (EXACT_BASE2 >> (i+1)); j++) begin    
                    
                    for (int k = 0 ; k < i; k++) begin
                        z[i][(i+1)*j+k] = (z[i-1][(2*i)*j+k] && v[i-1][2*j+1]) || (z[i-1][(2*i)*j+(i+k)] && ~v[i-1][2*j+1]);
                    end

                    z[i][(i+1)*j+i] =v[i-1][2*j+1];
                    v[i][j]         = &v[i-1][2*j +: 2];        

                end
            end
        end

    `endif

    always_comb begin
        out = {v[$clog2(DWIDTH)-1][0], z[$clog2(DWIDTH)-1][$clog2(DWIDTH)-1:0]};
    end

// // FOR DEBUGGING
// `ifdef BIT16

//     // 4-Bit Leading Zero Counter
//     always_comb begin
//         for (int i = 0; i < (EXACT_BASE2 >> 2); i++) begin
//             z[1][2*i  ] = (z[0][2*i] && v[0][2*i+1]) || (z[0][2*i+1] && ~v[0][2*i+1]);
//             z[1][2*i+1] =  v[0][2*i+1];
//             v[1][  i  ] = &v[0][2*i +: 2]; 
//         end
//     end
    
//     // 8-Bit Leading Zero Counter
//     always_comb begin
//         for (int i = 0; i < (EXACT_BASE2 >> 3) ; i++) begin
//             z[2][3*i  ] = (z[1][4*i  ] && v[1][2*i+1]) || (z[1][4*i+2] && ~v[1][2*i+1]);
//             z[2][3*i+1] = (z[1][4*i+1] && v[1][2*i+1]) || (z[1][4*i+3] && ~v[1][2*i+1]);
//             z[2][3*i+2] =  v[1][2*i+1];
//             v[2][  i  ] = &v[1][2*i +: 2];
//         end
//     end

//     // 16-Bit Leading Zero Counter
//     always_comb begin
//         for (int i = 0; i < (EXACT_BASE2 >> 4) ; i++) begin
//             z[3][4*i  ] = (z[2][6*i  ] && v[2][2*i+1]) || (z[2][6*i+3] && ~v[2][2*i+1]);
//             z[3][4*i+1] = (z[2][6*i+1] && v[2][2*i+1]) || (z[2][6*i+4] && ~v[2][2*i+1]);
//             z[3][4*i+2] = (z[2][6*i+2] && v[2][2*i+1]) || (z[2][6*i+5] && ~v[2][2*i+1]);
//             z[3][4*i+3] =   v[2][2*i+1];
//             v[3][  i  ] =  &v[2][2*i +: 2];
//         end
//     end

//     always_comb begin
//         out = {v[3][0], z[3][3:0]};
//     end

// `elsif BIT8

//     // 4-Bit Leading Zero Counter
//     always_comb begin
//         for (int i = 0; i < (EXACT_BASE2 >> 2); i++) begin
//             z[1][2*i  ] = (z[0][2*i] && v[0][2*i+1]) || (z[0][2*i+1] && ~v[0][2*i+1]);
//             z[1][2*i+1] =  v[0][2*i+1];
//             v[1][  i  ] = &v[0][2*i +: 2]; 
//         end
//     end
    
//     // 8-Bit Leading Zero Counter
//     always_comb begin
//         for (int i = 0; i < (EXACT_BASE2 >> 3) ; i++) begin
//             z[2][3*i  ] = (z[1][4*i  ] && v[1][2*i+1]) || (z[1][4*i+2] && ~v[1][2*i+1]);
//             z[2][3*i+1] = (z[1][4*i+1] && v[1][2*i+1]) || (z[1][4*i+3] && ~v[1][2*i+1]);
//             z[2][3*i+2] =  v[1][2*i+1];
//             v[2][  i  ] = &v[1][2*i +: 2];
//         end
//     end

//     always_comb begin
//         out = {v[2][0], z[2][2:0]};
//     end
// `else
//     always_comb begin
//         out = {v[$clog2(DWIDTH)-1][0], z[$clog2(DWIDTH)-1][$clog2(DWIDTH)-1:0]};
//     end
// `endif

endmodule
