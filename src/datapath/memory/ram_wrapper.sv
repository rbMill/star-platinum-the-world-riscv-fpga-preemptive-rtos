module ram_wrapper (
	input 	logic			clk,
	input	logic			reset_n,
	input	logic	[ 2:0] 	size,
	input	logic	[31:0]	address,
	input	logic			load_enable,
	input	logic			write_enable,
	input	logic	[63:0]	write_data,
	output	logic	[63:0]	read_data,
	output	logic			mm_done
);

	logic		active;
	logic [1:0]	mem_wait;

	logic [3:0][7:0] data_in;
	logic [3:0][7:0] data_out;
	
	logic [13:0] working_addr;
	logic [ 3:0] byteena;

	logic wren;


	ram_1port ram (
		.clock		(clk),
		.clken		(reset_n),
		.address 	(working_addr),
		.wren		(wren),
		.data		(data_in),
		.q			(data_out),
		.byteena	(byteena)
	);
	
	
	always_comb
		working_addr = address[15:2];


	always_comb begin : wren_update
		wren = write_enable & ~|(size[1:0] & address[1:0]);
	end


	always_comb begin : byte_ena_update
		case (size[1:0])
			2'b00  :
				case (address[1:0])
					2'b00  : byteena = 4'b0001;
					2'b01  : byteena = 4'b0010;
					2'b10  : byteena = 4'b0100;
					2'b11  : byteena = 4'b1000;

					default: byteena = 4'b0000;
				endcase

			2'b01  :
				case (address[1:0])
					2'b00  : byteena = 4'b0011;
					2'b10  : byteena = 4'b1100;

					default: byteena = 4'b0000;
				endcase

			2'b10  :
				case (address[1:0])
					2'b00  : byteena = 4'b1111;
					default: byteena = 4'b0000;
				endcase

			default: byteena = 4'b0000;
		endcase
	end
	

	always_comb begin : data_in_update
		case (size[1:0])
			2'b00  :
				case (address[1:0])
					2'b00  : data_in = {24'bX, write_data[7:0]};
					2'b01  : data_in = {16'bX, write_data[7:0], 8'b0};
					2'b10  : data_in = {8'bX, write_data[7:0], 16'b0};
					2'b11  : data_in = {write_data[7:0], 24'b0};
					default: data_in = 32'bX;
				endcase

			2'b01  :
				case (address[1:0])
					2'b00  : data_in = {16'b0, write_data[15:0]}; 
					2'b10  : data_in = {write_data[15:0], 16'b0}; 

					default: data_in = 32'bX;
				endcase

			2'b10  :
				case (address[1:0])
					2'b00  : data_in = write_data[31:0];

					default: data_in = 32'bX; 
				endcase

			default: data_in = 32'bX;
		endcase
	end
	
	
	always_comb begin : read_data_update
		case (size[1:0])
			2'b00 : case (address[1:0])
					2'b00  : read_data = {{24{size[2] & data_out[0][7]}}, data_out[0]}; 
					2'b01  : read_data = {{24{size[2] & data_out[1][7]}}, data_out[1]}; 
					2'b10  : read_data = {{24{size[2] & data_out[2][7]}}, data_out[2]}; 
					2'b11  : read_data = {{24{size[2] & data_out[3][7]}}, data_out[3]}; 

					default: read_data = 32'bX;
				endcase

			2'b01 : case (address[1:0])
					2'b00  : read_data = {{16{size[2] & data_out[1][7]}}, data_out[1:0]}; 
					2'b10  : read_data = {{16{size[2] & data_out[3][7]}}, data_out[3:2]}; 

					default: read_data = 32'bX;
				endcase

			2'b10 :	case (address[1:0])
					2'b00  : read_data = data_out;
				 
					default: read_data = 32'bX;
				endcase

			default: read_data = 32'bX; 
		endcase
	end


	always_ff @( posedge clk ) begin : active_update
		if (~reset_n)
			active <= 1'b0;
		else if (active & (mem_wait == 0))
			active <= load_enable | write_enable;
		else if (load_enable | write_enable)
			active <= 1'b1;
	end


	always_ff @( posedge clk ) begin : mem_wait_update
		if (~reset_n)
			mem_wait <= 2'b00;
		else if (active)
			mem_wait <= mem_wait - 1'b1;
		else if (load_enable | write_enable)
			mem_wait <= 2'b11;
	end
	
	
	always_ff @( posedge clk ) begin : mm_done_update
		if (~reset_n)
			mm_done <= 1'b0;
		else if (active)
			mm_done <= mem_wait == 0;
		else
			mm_done <= 1'b0;
	end

endmodule