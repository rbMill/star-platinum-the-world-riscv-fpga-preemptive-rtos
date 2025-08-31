module inst_decoder #(
    parameter WIDTH = 32
) (
    input  [WIDTH-1:0] inst,
    input  [2:0      ] state,
    output             ld,
    output             wr,
    output [6:0      ] opcode,
    output [2:0      ] funct3,
    output [6:0      ] funct7,
    output [1:0      ] immsrc
);
    
    

endmodule