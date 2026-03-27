module fp_classify (
    input  logic [63:0] rs1_i,
    input  logic [4:0]  ctrl_i,   // control signals
    output logic [9:0]  rd_o
);
    logic isDouble;
    logic isSingle;
    logic [9:0] rd_out;   // internal wire for submodule output

    // Decode control signals
    assign isSingle = (ctrl_i == 5'b11100); // fclass.s
    assign isDouble = (ctrl_i == 5'b11101); // fclass.d

    // Instantiate submodule
    classify u_classify (
        .rs1_i(rs1_i),
        .isDouble(isDouble),
        .rd_o(rd_out)
    );

    // Select output
    always_comb begin
        if (isSingle || isDouble)
            rd_o = rd_out;   // valid classify result
        else
            rd_o = 10'b0;         // No Operation
    end

endmodule