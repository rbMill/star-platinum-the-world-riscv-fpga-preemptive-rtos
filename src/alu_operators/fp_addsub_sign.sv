module fp_addsub_sign (
    input   logic sign_a,
    input   logic sign_b,
    input   logic manta_lt_mantb,
    input   logic mode,
    output  logic sign_o
);
    
    always_comb begin
        sign_o =    ( sign_a && !sign_b && !manta_lt_mantb) ||
                    ( mode   && !sign_b &&  manta_lt_mantb) ||
                    (!mode   &&  sign_b &&  manta_lt_mantb) ||
                    ( sign_a &&  sign_b && !manta_lt_mantb);
    end

endmodule