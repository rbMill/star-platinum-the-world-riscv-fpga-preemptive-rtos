module mux4 #(
	parameter	DATA_WIDTH = 32
) (
	input	logic	[1:0]				sel,
	input	logic	[DATA_WIDTH-1:0] 	src0,
	input	logic	[DATA_WIDTH-1:0]  	src1,
	input	logic	[DATA_WIDTH-1:0] 	src2,
	input	logic	[DATA_WIDTH-1:0]  	src3,
	output	logic	[DATA_WIDTH-1:0]	mux_out
);

	always_comb begin
		case (sel)
			2'b00 : mux_out = src0;
			2'b01 : mux_out = src1;
			2'b10 : mux_out = src2;
			2'b11 : mux_out = src3;
		endcase
	end

endmodule