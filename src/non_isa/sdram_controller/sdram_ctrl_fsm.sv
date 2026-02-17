
module sdram_ctrl_fsm import sdram_ctrl_pkg::*; #(
    parameter   RD_BURST_LENGTH = 8,

    parameter   AXI_ID_WIDTH = 8,
    parameter   AXI_ADDR_WIDTH = 32,
    parameter   AXI_DATA_WIDTH = 32
) (

    // SDRAM signals
    output  logic           sdram_cke,
    output  logic   [ 1:0]  sdram_ba,
    output  logic   [12:0]  sdram_addr,
    output  logic   [31:0]  sdram_dq,
    output  logic   [ 3:0]  sdram_dqm,
    output  logic           sdram_cas_n,
    output  logic           sdram_ras_n,
    output  logic           sdram_we_n,
    output  logic           sdram_cs_n,

    // Global signals
    input   logic   clk,
    input   logic   reset_n,

    // AXI signals
    output  logic   s_axi_awready,
    output  logic   s_axi_wready,
    output  logic   [AXI_ID_WIDTH-1:0]      s_axi_bid,
    output  logic   [1:0]                   s_axi_bresp,
    output  logic                           s_axi_bvalid,
    output  logic   s_axi_arready,
    output  logic   [AXI_ID_WIDTH-1:0]      s_axi_rid,
    output  logic   [AXI_DATA_WIDTH-1:0]    s_axi_rdata,
    output  logic                           s_axi_rlast,
    output  logic   [1:0]                   s_axi_rresp,
    output  logic                           s_axi_rvalid,

    // Internal signals
    input   sdram_main_state_t  next_state,
    input   logic   [ 2:0]      next_substate,
    input   logic   [13:0]      next_count,
    input   logic   [ 7:0]      next_burst_cntr,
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
    input   logic   [ 7:0]      next_wr_id,
    input   logic   [ 7:0]      next_rd_id,
    input   logic               next_awready,
    input   logic               next_wready,
    input   logic   [ 7:0]      next_bid,
    input   logic               next_bvalid,
    input   logic               next_arready,
    input   logic   [31:0]      next_rdata,
    input   logic               next_rlast,
    input   logic               next_rvalid,
    input   logic               next_wr_buffer,
    output  sdram_main_state_t  state,
    output  logic   [ 2:0]      substate,
    output  logic   [13:0]      count,
    output  logic   [ 7:0]      burst_cntr,
    output  logic   [ 9:0]      refresh_cntr,
    output  logic   [31:0]      dq_buffer,
    output  logic   [ 7:0]      wr_id_buffer,
    output  logic   [ 7:0]      rd_id_buffer,
    output  logic   [31:0]      addr_buffer,
    output  logic   [31:0]      read_buffer [0:RD_BURST_LENGTH-1]
);


    always_ff @( posedge clk ) begin : state_update
        if (~reset_n)
            state <= MAIN_INIT;
        else
            state <= next_state;
    end


    always_ff @( posedge clk ) begin : substate_update
        if (~reset_n)
            substate <= 3'b0;
        else
            substate <= next_substate;
    end


    always_ff @( posedge clk ) begin : count_update
        if (~reset_n)
            count <= 14'd10_000;
        else
            count <= next_count;
    end


    always_ff @( posedge clk ) begin : burst_cntr_update
        if (~reset_n)
            burst_cntr <= 8'b0;
        else
            burst_cntr <= next_burst_cntr;
    end


    always_ff @( posedge clk ) begin : refresh_cntr_update
        if (~reset_n)
            refresh_cntr <= 10'b0;
        else
            refresh_cntr <= next_refresh_cntr;
    end


    always_ff @( posedge clk ) begin : dq_buffer_update
        if (~reset_n)
            dq_buffer <= 32'b0;
        else
            dq_buffer <= sdram_dq;
    end


    always_ff @( posedge clk ) begin : wr_id_buffer_update
        if (~reset_n)
            wr_id_buffer <= 8'b0;
        else
            wr_id_buffer <= next_wr_id;
    end


    always_ff @( posedge clk ) begin : rd_id_buffer_update
        if (~reset_n)
            rd_id_buffer <= 8'b0;
        else
            rd_id_buffer <= next_rd_id;
    end


    always_ff @( posedge clk ) begin : sdram_dq_update
        if (~reset_n)
            sdram_dq <= 'Z;
        else if (next_drive_dq)
            sdram_dq <= next_dq;
        else
            sdram_dq <= 'Z;
    end


    always_ff @( posedge clk ) begin : sdram_dqm_update
        if (~reset_n)
            sdram_dqm <= 4'b0;
        else
            sdram_dqm <= next_dqm;
    end


    always_ff @( posedge clk ) begin : sdram_addr_update
        if (~reset_n)
            sdram_addr <= 13'b0;
        else
            sdram_addr <= next_addr;
    end


    always_ff @( posedge clk ) begin : sdram_ba_update
        if (~reset_n)
            sdram_ba <= 2'b0;
        else
            sdram_ba <= next_ba;
    end


    always_ff @( posedge clk ) begin : sdram_cke_update
        if (~reset_n)
            sdram_cke <= 1'b1;
    end


    always_ff @( posedge clk ) begin : sdram_we_update
        if (~reset_n)
            sdram_we_n <= 1'b1;
        else
            sdram_we_n <= next_we_n;
    end


    always_ff @( posedge clk ) begin : sdram_cas_update
        if (~reset_n)
            sdram_cas_n <= 1'b1;
        else
            sdram_cas_n <= next_cas_n;
    end


    always_ff @( posedge clk ) begin : sdram_ras_update
        if (~reset_n)
            sdram_ras_n <= 1'b1;
        else
            sdram_ras_n <= next_ras_n;
    end


    always_ff @( posedge clk ) begin : sdram_cs_update
        if (~reset_n)
            sdram_cs_n <= 1'b1;
        else
            sdram_cs_n <= next_cs_n;
    end


    always_ff @( posedge clk ) begin : addr_buffer_update
        if (~reset_n)
            addr_buffer <= 32'b0;
        else
            addr_buffer <= next_addr_buffer;
    end


    always_ff @( posedge clk ) begin : axi_awready_update
        if (~reset_n)
            s_axi_awready <= 1'b0;
        else
            s_axi_awready <= next_awready;
    end


    always_ff @( posedge clk ) begin : axi_wready_update
        if (~reset_n)
            s_axi_wready <= 1'b0;
        else
            s_axi_wready <= next_wready;
    end


    always_ff @( posedge clk ) begin : axi_bid_update
        if (~reset_n)
            s_axi_bid <= 8'b0;
        else
            s_axi_bid <= next_bid;
    end


    always_ff @( posedge clk ) begin : axi_bvalid_update
        if (~reset_n)
            s_axi_bvalid <= 1'b0;
        else
            s_axi_bvalid <= next_bvalid;
    end


    always_ff @( posedge clk ) begin : axi_bresp_update
        if (~reset_n)
            s_axi_bresp <= 2'b0;
    end


    always_ff @( posedge clk ) begin : axi_arready_update
        if (~reset_n)
            s_axi_arready <= 1'b0;
        else
            s_axi_arready <= next_arready;
    end


    always_ff @( posedge clk ) begin : axi_rid_update
        if (~reset_n)
            s_axi_rid <= 8'b0;
    end


    always_ff @( posedge clk ) begin : axi_rdata_update
        if (~reset_n)
            s_axi_rdata <= 32'b0;
        else
            s_axi_rdata <= next_rdata;
    end


    always_ff @( posedge clk ) begin : axi_rlast_update
        if (~reset_n)
            s_axi_rlast <= 1'b0;
        else
            s_axi_rlast <= next_rlast;
    end


    always_ff @( posedge clk ) begin : axi_rvalid_update
        if (~reset_n)
            s_axi_rvalid <= 1'b0;
        else
            s_axi_rvalid <= next_rvalid;
    end


    always_ff @( posedge clk ) begin : axi_rresp_update
        if (~reset_n)
            s_axi_rresp <= 2'b00;
    end


    generate
        for (genvar i = 0; i < 8; i++) begin
            
            always_ff @( posedge clk ) begin : read_buffer_update
                if (next_wr_buffer & (count == i))
                    read_buffer[i] <= dq_buffer;
            end

        end
    endgenerate


    
endmodule