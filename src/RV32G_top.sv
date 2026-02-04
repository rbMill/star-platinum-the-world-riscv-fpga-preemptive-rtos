`include "include/define.vh"
`define ASSIGN_PORT(y,x) .s_``x (s``y``_``x``)


module RV32G_top(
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

	input	logic			CLOCK0_50,

	input	logic			UART_RX,
	output	logic			UART_TX,

	output	logic			SD_CLK,
	inout	logic			SD_CMD,
	inout	logic	[3:0]	SD_DATA
	
);

	logic	ninit_done;
	logic	reset_n;

	logic	clock;

	logic	scl_in;
	logic	scl_oe;
	logic	sda_in;
	logic	sda_oe;

	`TOP_AXI_IF(0);

	// AXI bus for core and peripherals
	axi_if	bus(clock, reset_n);

	rv32g_sys	sys		(.*);

	// // Reset IP: reset on bootup and initialization
	reset_release rst_src (.*);

	// // PLL IP: clock generator
	pll_ip clock_gen (
		.refclk		(CLOCK0_50),
		.rst		(ninit_done),
		.locked		(reset_n),
		.clock		(clock)
	);
	
	// Instantiate core
	core_wrapper	core0	(
		.*,
		`ASSIGN_PORT(0,axi_araddr),
		`ASSIGN_PORT(0,axi_arburst),
		`ASSIGN_PORT(0,axi_arid),
		`ASSIGN_PORT(0,axi_arlen),
		`ASSIGN_PORT(0,axi_arlock),
		`ASSIGN_PORT(0,axi_arprot),
		`ASSIGN_PORT(0,axi_arready),
		`ASSIGN_PORT(0,axi_arsize),
		`ASSIGN_PORT(0,axi_arvalid),

		`ASSIGN_PORT(0,axi_awaddr),
		`ASSIGN_PORT(0,axi_awburst),
		`ASSIGN_PORT(0,axi_awid),
		`ASSIGN_PORT(0,axi_awlen),
		`ASSIGN_PORT(0,axi_awlock),
		`ASSIGN_PORT(0,axi_awprot),
		`ASSIGN_PORT(0,axi_awready),
		`ASSIGN_PORT(0,axi_awsize),
		`ASSIGN_PORT(0,axi_awvalid),

		`ASSIGN_PORT(0,axi_bid),
		`ASSIGN_PORT(0,axi_bready),
		`ASSIGN_PORT(0,axi_bresp),
		`ASSIGN_PORT(0,axi_bvalid),

		`ASSIGN_PORT(0,axi_rdata),
		`ASSIGN_PORT(0,axi_rid),
		`ASSIGN_PORT(0,axi_rlast),
		`ASSIGN_PORT(0,axi_rready),
		`ASSIGN_PORT(0,axi_rresp),
		`ASSIGN_PORT(0,axi_rvalid),

		`ASSIGN_PORT(0,axi_wdata),
		`ASSIGN_PORT(0,axi_wlast),
		`ASSIGN_PORT(0,axi_wready),
		`ASSIGN_PORT(0,axi_wstrb),
		`ASSIGN_PORT(0,axi_wvalid)
	);
	// riscv_core	core0		(.*);
	
	// Main Memory: 64 MB SDRAM
	// sdram_ctrl	mem_ctrl	(.*);
	

endmodule