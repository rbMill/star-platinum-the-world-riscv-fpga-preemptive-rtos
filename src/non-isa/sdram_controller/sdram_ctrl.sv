import sdram_ctrl_pkg::*;


module sdram_ctrl #(
    parameter logic [2:0] CAS_LATENCY = 3,
    parameter logic [2:0] RD_BURST_LENGTH = 3
) (
    axi_if          bus,
    sdram_if        mem
);


    sdram_main_state_t state;
    sdram_main_state_t next_state;

    logic   [ 1:0]  substate;
    logic   [ 1:0]  next_substate;

    logic   [13:0]  count;
    logic   [13:0]  next_count;

    logic   [ 9:0]  refresh_cntr;
    logic   [ 9:0]  next_refresh_cntr;

    logic   [31:0]  addr_buffer;
    logic   [31:0]  dq_buffer;
    logic           next_drive_dq;
    logic   [31:0]  next_addr_buffer;
    logic   [31:0]  next_dq;
    logic   [ 3:0]  next_dqm;

    logic   [ 1:0]  next_ba;
    logic   [12:0]  next_addr;

    logic   next_we_n;
    logic   next_cas_n;
    logic   next_ras_n;
    logic   next_cs_n;

    logic   next_awready;
    logic   next_wready;


    // Use the AXI clock as SDRAM clock
    assign mem.sdram_clk = bus.axi_clock;


    sdram_ctrl_fsm  fsm     (.*);

    sdram_ctrl_comb #(
        .CAS_LATENCY        (CAS_LATENCY),
        .RD_BURST_LENGTH    (RD_BURST_LENGTH)
    ) comb (
        .*,
        .sdram_dq   (dq_buffer)
    );

    
endmodule