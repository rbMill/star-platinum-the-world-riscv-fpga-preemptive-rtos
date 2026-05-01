module regfile #(
	parameter	DATA_WIDTH 	= 32,
	parameter	PAD_WIDTH 	= 0,
	parameter	COUNT		= 32,
	parameter	INT_MODE	= 1,
	localparam	ADDR_WIDTH 	= $clog2(COUNT)
) (
	input	logic								clock,
	input	logic								reset_n,
	input	logic	[ADDR_WIDTH-1:0]			read_addr1,
	input	logic	[ADDR_WIDTH-1:0]			read_addr2,
	input	logic	[ADDR_WIDTH-1:0]			read_addr3,
	input	logic	[ADDR_WIDTH-1:0]			return_addr,
	input	logic								write_enable,
	input	logic	[DATA_WIDTH+PAD_WIDTH-1:0]	write_data,
	output	logic	[DATA_WIDTH+PAD_WIDTH-1:0]	read_data1,
	output	logic	[DATA_WIDTH+PAD_WIDTH-1:0]	read_data2,
	output	logic	[DATA_WIDTH+PAD_WIDTH-1:0]	read_data3
);

	logic	[DATA_WIDTH-1:0] mem [0:COUNT-1];
	
	generate

		if (INT_MODE)
			assign mem[0] = 32'b0;

		for (genvar i = INT_MODE; i < COUNT; i++) begin
			always_ff @(posedge clock) begin
				if (~reset_n)
					mem[i] <= {DATA_WIDTH{1'b0}};
				else if (write_enable && (return_addr == i))
					mem[i] <= write_data[DATA_WIDTH-1:0];
			end
		end
		
	endgenerate
	
	
	always_ff @(negedge clock) begin
		if (write_enable & (return_addr == read_addr1) & (INT_MODE == 0 | |return_addr))
			read_data1 <= {{PAD_WIDTH{1'b0}}, write_data[DATA_WIDTH-1:0]};
		else
			read_data1 <= {{PAD_WIDTH{1'b0}}, mem[read_addr1]};
	end
	
	
	always_ff @(negedge clock) begin
		if (write_enable & (return_addr == read_addr2) & (INT_MODE == 0 | |return_addr))
			read_data2 <= {{PAD_WIDTH{1'b0}}, write_data[DATA_WIDTH-1:0]};
		else
			read_data2 <= {{PAD_WIDTH{1'b0}}, mem[read_addr2]};
	end


	always_ff @(negedge clock) begin
		if (write_enable & (return_addr == read_addr3) & (INT_MODE == 0 | |return_addr))
			read_data3 <= {{PAD_WIDTH{1'b0}}, write_data[DATA_WIDTH-1:0]};
		else
			read_data3 <= {{PAD_WIDTH{1'b0}}, mem[read_addr3]};
	end

endmodule