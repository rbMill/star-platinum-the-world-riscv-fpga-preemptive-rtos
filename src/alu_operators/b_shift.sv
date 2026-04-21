`timescale 1ns/100ps

// Reversible Barrel Shifter
module b_shift #(
    parameter  DWIDTH = 32,
    parameter INT_SWIDTH = $clog2(DWIDTH),
    parameter EXACT_BASE2 = 2**$clog2(DWIDTH),
    parameter DIFF_FROM_BASE2 = 2**$clog2(DWIDTH) - DWIDTH
) (
    input  logic [      DWIDTH - 1 : 0] in,
    input  logic [  INT_SWIDTH - 1 : 0] s,
    input  logic                        lr,     // lr = 0 -> Left Shift ; lr = 1 -> Right Shift
    input  logic                        m,      // Mode: 0 -> Logical Right Shift
    output logic [      DWIDTH - 1 : 0] out     // Mode: 1 -> Arithmetic Right Shift
);

    /*verilator tracing_off*/

    logic [DWIDTH - 1 : 0] mux [INT_SWIDTH - 1 : 0];

    generate
        if (EXACT_BASE2 != DWIDTH) begin
            logic [EXACT_BASE2-1:0] out_buf;
            b_shift #(EXACT_BASE2) shifter (.in({in, DIFF_FROM_BASE2'(0)}),
                                            .m(m),
                                            .lr(lr),
                                            .s(s),
                                            .out(out_buf));
            assign out = out_buf[EXACT_BASE2-1 -: DWIDTH];
        end

        else begin
            always_comb begin
                mux[0][         0] = s[0] ? ( lr ? in[1] :             0 ) : in[         0];
                mux[0][DWIDTH - 1] = s[0] ? ( lr ? (m & in[DWIDTH-1]) : in[DWIDTH - 2]) : in[DWIDTH - 1];
                for (int i = 1 ; i < (DWIDTH - 1) ; i++ ) begin
                    mux[0][i] = s[0] ? ( lr ? in[i+1] : in[i-1] ) : in[i];
                end 

                for (int i = 1 ; i < INT_SWIDTH ; i++ ) begin
                    for (int j = 0; j < DWIDTH ; j++ ) begin
                        if      (j < 2**i)             mux[i][j] = s[i] ? ( lr ? mux[i-1][2**i + j] : 0)                  : mux[i-1][j];
                        else if (j >= (DWIDTH - 2**i)) mux[i][j] = s[i] ? ( lr ? (m & in[DWIDTH-1]) : mux[i-1][j - 2**i]) : mux[i-1][j];
                        else                           mux[i][j] = s[i] ? ( lr ? mux[i-1][j + 2**i] : mux[i-1][j - 2**i]) : mux[i-1][j];
                    end
                end
                
                out = mux[INT_SWIDTH-1];
            end
        end
    endgenerate

endmodule
