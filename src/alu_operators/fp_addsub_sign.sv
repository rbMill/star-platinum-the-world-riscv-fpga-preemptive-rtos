`ifdef VERILATOR
    `include "include/typedefs.sv"
`endif

import typedefs::*;
module fp_addsub_sign (
    input   logic sign_a,
    input   logic sign_b,
    input   rm_t  rm,
    input   logic mag_eq,
    input   logic manta_lt_mantb,
    input   logic mode,
    output  logic sign_o
);
    logic sign_buf;
    always_comb begin

        sign_buf =  ( sign_a && !sign_b && !manta_lt_mantb) ||
                    ( mode   && !sign_b &&  manta_lt_mantb) ||
                    (!mode   &&  sign_b &&  manta_lt_mantb) ||
                    ( sign_a &&  sign_b && !manta_lt_mantb);

        // Special Case
        if (mag_eq) begin
            case ({mode, sign_a, sign_b})
                3'b001 : sign_o = rm == RDN;    // +a + -b = +0.0 but -0.0 if RDN
                3'b010 : sign_o = rm == RDN;    // -a + +b = +0.0 but -0.0 if RDN
                3'b100 : sign_o = rm == RDN;    // +a - +b = +0.0 but -0.0 if RDN
                3'b111 : sign_o = rm == RDN;    // -a - -b = +0.0 but -0.0 if RDN
                default: sign_o = sign_a;
            endcase
        end
        else begin
            sign_o = sign_buf;
        end
    end

endmodule