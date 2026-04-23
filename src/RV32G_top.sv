`include "include/define.vh"


module RV32G_top(
	input	logic			CLOCK0_50,
	
	output             SDRAM_CLK,
	output             SDRAM_CKE,
	output   [12: 0]   SDRAM_ADDR,
	output   [ 1: 0]   SDRAM_BA,
	inout    [31: 0]   SDRAM_DQ,
	output             SDRAM_CS_N,
	output             SDRAM_WE_N,
	output             SDRAM_CAS_N,
	output             SDRAM_RAS_N,
	output   [ 3: 0]   SDRAM_DQM,


	// output	logic			SD_CLK,
	// inout	logic			SD_CMD,
	// inout	logic	[3:0]	SD_DATA,
	
	input	logic			UART_RX,
	output	logic			UART_TX
);

	logic	ninit_done;
	logic	ninit_buffer;
	logic	rst;

	logic	reset_async;
	logic	reset_buffer1;
	logic	reset_buffer2;
	logic	reset_n;

	logic	clock;
	logic	p_clock;

	logic	scl_in;
	logic	scl_oe;
	logic	sda_in;
	logic	sda_oe;

	logic  	[31:0]	data_out;
	logic			data_en;

	logic	irq_uart;
	logic	irq_i2c;

	logic	soft_intr;
	logic	timer_intr;

	logic	[63:0]	mtime;


	`TOP_AXI_IF(0)
	`TOP_AXI_IF(1)

	// AXI bus for core and peripherals
	axi_if	bus(clock, reset_n);

	rv32g_sys	sys		(.*);

	// // Reset IP: reset on bootup and initialization
	reset_release rst_src (.*);

	// // PLL IP: clock generator
	pll_ip clock_gen (
		.refclk		(CLOCK0_50),
		.rst		(rst),
		.locked		(reset_async),
		.clock		(clock),
		.p_clock	(p_clock)
	);
	
	// Instantiate core
	core_wrapper	core0	(
		.*,
		`ASSIGN_TOP_PORTS(0),
		`ASSIGN_TOP_PORTS(1)
	);

	// riscv_core	core0		(.*);
	
	// Main Memory: 64 MB SDRAM
	// sdram_ctrl	mem_ctrl	(.*);

	always_ff @( posedge CLOCK0_50 ) begin : ninit_buffer_update
		ninit_buffer <= ninit_done;
	end


	always_ff @( posedge CLOCK0_50 ) begin : rst_update
		rst <= ninit_buffer;
	end


	always_ff @( posedge clock ) begin : reset_buffer1_update
		reset_buffer1 <= reset_async;
	end


	always_ff @( posedge clock ) begin : reset_buffer2_update
		reset_buffer2 <= reset_buffer1;
	end


	always_ff @( posedge clock ) begin : reset_n_update
		reset_n <= reset_buffer2;
	end

	assign SDRAM_DQ = data_en ? data_out : 'Z;
	

endmodule