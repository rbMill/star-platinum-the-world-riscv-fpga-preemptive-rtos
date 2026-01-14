
module debounce #(parameter BUT_NUM = 1, parameter TIME = 5)(
    input  logic               clk,
    input  logic [BUT_NUM-1:0] in,
    output logic [BUT_NUM-1:0] out
);

    logic [31:0] [0 : BUT_NUM - 1] count = 0;

    generate
        for(genvar i = 0 ; i < BUT_NUM ; i++) begin
            always_ff @( posedge clk ) begin : blockName
                out[i]   <= (count[i] % TIME == 0) ? in[i] : out[i];
                count[i] <= (count[i] + 1); 
            end
        end
    endgenerate
endmodule
