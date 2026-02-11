`ifdef VERILATOR
    `include "src/alu_operators/fp_addsub_sign.sv"
    `include "include/typedefs.sv"
`endif

import typedefs::*;
module fma_addsign (
    input   logic signa_i,
    input   logic signb_i,
    input   rm_t  rm_i,
    input   logic isFPMul_i,
    input   logic mag_eq_i,
    input   logic manta_lt_mantb_i,
    input   logic mode_i,
    output  logic sign_o
);
    
    logic sign_buf;
    fp_addsub_sign sign (.signa_i(signa_i),
                         .signb_i(signb_i),
                         .rm_i(rm_i),
                         .mag_eq_i(mag_eq_i),
                         .manta_lt_mantb_i(manta_lt_mantb_i),
                         .mode_i(mode_i),
                         .sign_o(sign_buf));

    always_comb begin
        if (isFPMul_i) begin
            sign_o = signa_i;
        end
        else begin
            sign_o = sign_buf;
        end
    end


endmodule