module RV32G_top(
	sdram_if.controller	mem,

	input	logic	CLOCK0_50
);

	logic	ninit_done;
	logic	reset_n;

	logic	clock;

	// AXI bus for core and peripherals
	axi_if	bus(clock, reset_n);

	// Reset IP: reset on bootup and initialization
	reset_release rst_src (.*);

	// PLL IP: clock generator
	pll_source clock_gen (
		.refclk		(CLOCK0_50),
		.rst		(ninit_done),
		.locked		(reset_n),
		.core_clk	(clock)
	);
	
	// Instantiate core
	riscv_core	core0		(.*, .clock (CLOCK0_50));
	
	// Main Memory: 64 MB SDRAM
	sdram_ctrl	mem_ctrl	(.*);
	

endmodule