module mux2 #(
	parameter	DATA_WIDTH = 32
) (
	input	logic					    sel,
	input	logic	[DATA_WIDTH-1:0] 	src0,
	input	logic	[DATA_WIDTH-1:0]  	src1,
	output	logic	[DATA_WIDTH-1:0]	mux_out
);

	always_comb begin
		case (sel)
			1'b0 : mux_out = src0;
			1'b1 : mux_out = src1;
		endcase
	end

endmodule