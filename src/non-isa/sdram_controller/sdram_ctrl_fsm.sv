import sdram_ctrl_pkg::*;


module sdram_ctrl_fsm (
    axi_if.s_outbound   bus,
    sdram_if.controller mem,

    input   sdram_main_state_t  next_state,
    input   logic   [ 1:0]      next_substate,
    input   logic   [13:0]      next_count,
    input   logic   [ 9:0]      next_refresh_cntr,
    input   logic   [31:0]      next_addr_buffer,
    input   logic               next_drive_dq,
    input   logic   [31:0]      next_dq,
    input   logic   [ 3:0]      next_dqm,
    input   logic   [ 1:0]      next_ba,
    input   logic   [12:0]      next_addr,
    input   logic               next_we_n,
    input   logic               next_cas_n,
    input   logic               next_ras_n,
    input   logic               next_cs_n,
    input   logic               next_awready,
    input   logic               next_wready,
    output  sdram_main_state_t  state,
    output  logic   [ 1:0]      substate,
    output  logic   [13:0]      count,
    output  logic   [ 9:0]      refresh_cntr,
    output  logic   [31:0]      dq_buffer,
    output  logic   [31:0]      addr_buffer
);


    always_comb
        mem.sdram_clk = 1'bZ;


    always_ff @( posedge bus.s_axi_clock ) begin : state_update
        if (~bus.s_axi_reset_n)
            state <= MAIN_INIT;
        else
            state <= next_state;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : substate_update
        if (~bus.s_axi_reset_n)
            substate <= 2'b0;
        else
            substate <= next_substate;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : count_update
        if (~bus.s_axi_reset_n)
            count <= 14'd10_000;
        else
            count <= next_count;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : refresh_cntr_update
        if (~bus.s_axi_reset_n)
            refresh_cntr <= 10'b0;
        else
            refresh_cntr <= next_refresh_cntr;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : dq_buffer_update
        if (~bus.s_axi_reset_n)
            dq_buffer <= 32'b0;
        else
            dq_buffer <= mem.sdram_dq;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : sdram_dq_update
        if (~bus.s_axi_reset_n)
            mem.sdram_dq <= 'Z;
        else if (next_drive_dq)
            mem.sdram_dq <= next_dq;
        else
            mem.sdram_dq <= 'Z;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : sdram_dqm_update
        if (~bus.s_axi_reset_n)
            mem.sdram_dqm <= 4'b0;
        else
            mem.sdram_dqm <= next_dqm;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : sdram_addr_update
        if (~bus.s_axi_reset_n)
            mem.sdram_addr <= 13'b0;
        else
            mem.sdram_addr <= next_addr;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : sdram_ba_update
        if (~bus.s_axi_reset_n)
            mem.sdram_ba <= 2'b0;
        else
            mem.sdram_ba <= next_ba;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : sdram_cke_update
        if (~bus.s_axi_reset_n)
            mem.sdram_cke <= 1'b1;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : sdram_we_update
        if (~bus.s_axi_reset_n)
            mem.sdram_we_n <= 1'b1;
        else
            mem.sdram_we_n <= next_we_n;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : sdram_cas_update
        if (~bus.s_axi_reset_n)
            mem.sdram_cas_n <= 1'b1;
        else
            mem.sdram_cas_n <= next_cas_n;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : sdram_ras_update
        if (~bus.s_axi_reset_n)
            mem.sdram_ras_n <= 1'b1;
        else
            mem.sdram_ras_n <= next_ras_n;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : sdram_cs_update
        if (~bus.s_axi_reset_n)
            mem.sdram_cs_n <= 1'b1;
        else
            mem.sdram_cs_n <= next_cs_n;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : addr_buffer_update
        if (~bus.s_axi_reset_n)
            addr_buffer <= 32'b0;
        else
            addr_buffer <= next_addr_buffer;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : axi_awready_update
        if (~bus.s_axi_reset_n)
            bus.s_axi_awready <= 1'b0;
        else
            bus.s_axi_awready <= next_awready;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : axi_wready_update
        if (~bus.s_axi_reset_n)
            bus.s_axi_wready <= 1'b0;
        else
            bus.s_axi_wready <= next_wready;
    end


    always_ff @( posedge bus.s_axi_clock ) begin : axi_bvalid_update
        if (~bus.s_axi_reset_n)
            bus.s_axi_bvalid <= 1'b1;
    end

    
endmodule