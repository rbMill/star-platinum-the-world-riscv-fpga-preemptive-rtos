module divsqrt_complement (
    input   logic [31:0] opa_i,
    input   logic [31:0] opb_i,
    input   logic        compa_i,
    input   logic        compb_i,
    output  logic [31:0] opa_o,
    output  logic [31:0] opb_o
);
    
    addsub #(32) num_complement (.mode_i(compa_i),
                                 .opa_i(0),
                                 .opb_i(opa_i),
                                 .out(opa_o));

    addsub #(32) den_complement (.mode_i(compb_i),
                                 .opa_i(0),
                                 .opb_i(opb_i),
                                 .out(opb_o));

endmodule