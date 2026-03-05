`ifdef VERILATOR
    `include "src/alu_operators/b_shift.sv"
`endif 

module logic_op (
    input   logic [31:0] opa_i,
    input   logic [31:0] opb_i,
    input   logic [ 2:0] ctrl_i,
    output  logic [31:0] out
);

    logic [31:0] shift_o;

    logic lr;
    always_comb begin
        lr  = ctrl_i != 3'd3;
    end

    logic m;
    always_comb begin
        m   = ctrl_i == 3'd5;
    end

    //Shifters
    b_shift shift  (.in(opa_i),
                    .s(opb_i[4:0]),
                    .lr(lr),
                    .m(m),
                    .out(shift_o));

    always_comb begin : LOGIC_OPERATIONS
        case (ctrl_i)
        3'd0: out = opa_i ^ opb_i;      // XOR
        3'd1: out = opa_i | opb_i;      // OR                        
        3'd2: out = opa_i & opb_i;      // AND
        3'd3: out = shift_o;            // SHIFT LEFT LOGICAL
        3'd4: out = shift_o;            // SHIFT RIGHT LOGICAL
        3'd5: out = shift_o;            // SHIFT RIGHT ARITHMETIC
        3'd6: out = 32'd0;              // NOP
        3'd7: out = 32'd0;              // NOP
        endcase
    end    
endmodule