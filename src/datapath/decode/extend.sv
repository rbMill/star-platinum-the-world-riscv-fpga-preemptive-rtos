module extend(
	input	logic	[ 2:0]	imm_src,
	input	logic	[31:0]	id_instr,
	output	logic	[63:0]	id_imm_ext
);

	always_comb begin
		case (imm_src)
			// I-type
			3'b000 : 	id_imm_ext = {{32{1'b0}}, {21{id_instr[31]}}, id_instr[30:20]};
			
			// S-type
			3'b001 : 	id_imm_ext = {{32{1'b0}}, {21{id_instr[31]}}, id_instr[30:25], id_instr[11:7]};
			
			// B-type
			3'b010 : 	id_imm_ext = {{32{1'b0}}, {20{id_instr[31]}}, id_instr[7], id_instr[30:25], id_instr[11:8], 1'b0};
			
			// U-type
			3'b011 : 	id_imm_ext = {{32{1'b0}}, id_instr[31], id_instr[30:12], 12'b0};
			
			// J-type
			3'b100 : 	id_imm_ext = {{32{1'b0}}, {12{id_instr[31]}}, id_instr[19:12], id_instr[20], id_instr[30:21], 1'b0};
		
			// CSR
			3'b101 :	id_imm_ext = {59'b0, id_instr[19:15]};
		
		
			default: 	id_imm_ext = 64'bX;
		endcase
	end

endmodule