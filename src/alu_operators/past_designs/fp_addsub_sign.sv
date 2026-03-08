`ifdef VERILATOR
    `include "include/typedefs.sv"
`endif

import typedefs::*;
module fp_addsub_sign (
    input   logic signa_i,
    input   logic signb_i,
    input   rm_t  rm_i,
    input   logic mag_eq_i,
    input   logic manta_lt_mantb_i,
    input   logic mode_i,
    output  logic sign_o
);
    logic sign_buf;
    always_comb begin

        sign_buf =  ( signa_i && !signb_i && !manta_lt_mantb_i) ||
                    ( mode_i   && !signb_i &&  manta_lt_mantb_i) ||
                    (!mode_i   &&  signb_i &&  manta_lt_mantb_i) ||
                    ( signa_i &&  signb_i && !manta_lt_mantb_i);

        // Special Case
        if (mag_eq_i) begin
            case ({mode_i, signa_i, signb_i})
                3'b001 : sign_o = rm_i == RDN;    // +a + -b = +0.0 but -0.0 if RDN
                3'b010 : sign_o = rm_i == RDN;    // -a + +b = +0.0 but -0.0 if RDN
                3'b100 : sign_o = rm_i == RDN;    // +a - +b = +0.0 but -0.0 if RDN
                3'b111 : sign_o = rm_i == RDN;    // -a - -b = +0.0 but -0.0 if RDN
                default: sign_o = signa_i;
            endcase
        end
        else begin
            sign_o = sign_buf;
        end
    end

endmodule