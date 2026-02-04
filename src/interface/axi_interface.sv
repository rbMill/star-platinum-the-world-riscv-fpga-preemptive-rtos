interface axi_if(
    input logic axi_clock,
    input logic reset_n
);
    
        // Global signals
        logic   axi_reset_n;

        // Write address channel
        logic   [ 7:0]  axi_awid;
        logic   [31:0]  axi_awaddr;
        logic   [ 7:0]  axi_awlen;
        logic   [ 2:0]  axi_awsize;
        logic   [ 1:0]  axi_awburst;
        logic   [ 2:0]  axi_awprot;
        logic           axi_awlock;
        logic   [ 7:0]  axi_awuser;     // For consideration, from master
        logic           axi_awvalid;
        logic           axi_awready;

        // Write data channel
        logic   [31:0]  axi_wdata;
        logic   [ 3:0]  axi_wstrb;
        logic           axi_wlast;
        logic   [ 7:0]  axi_wuser;      // For consideration, from master
        logic           axi_wvalid;
        logic           axi_wready;

        // Write response channel
        logic   [ 7:0]  axi_bid;
        logic   [ 1:0]  axi_bresp;
        logic   [ 7:0]  axi_buser;      // For consideration, from slave
        logic           axi_bvalid;
        logic           axi_bready;

        // Read address channel
        logic   [ 7:0]  axi_arid;
        logic   [31:0]  axi_araddr;
        logic   [ 7:0]  axi_arlen;
        logic   [ 2:0]  axi_arsize;
        logic   [ 1:0]  axi_arburst;
        logic           axi_arlock;
        logic   [ 2:0]  axi_arprot;
        logic   [ 7:0]  axi_aruser;     // For consideration, from master
        logic           axi_arvalid;
        logic           axi_arready;

        // Read data channel
        logic   [ 7:0]  axi_rid;
        logic   [31:0]  axi_rdata;
        logic   [ 1:0]  axi_rresp;
        logic           axi_rlast;
        logic   [ 7:0]  axi_ruser;      // For consideration, from slave
        logic           axi_rvalid;
        logic           axi_rready;


        // Synchronize axi_reset_n to axi_clock
        always_ff @( posedge axi_clock ) begin : synchronize_reset
            if (~reset_n)
                axi_reset_n <= 1'b0;
            else
                axi_reset_n <= reset_n;
        end


        modport m_write (

            // Global signals
            input   .m_axi_clock    (axi_clock),
            input   .m_axi_reset_n  (axi_reset_n),

            // Write address channel
            output  .m_axi_awid     (axi_awid),
            output  .m_axi_awaddr   (axi_awaddr),
            output  .m_axi_awlen    (axi_awlen),
            output  .m_axi_awsize   (axi_awsize),
            output  .m_axi_awburst  (axi_awburst),
            output  .m_axi_awlock   (axi_awlock),
            output  .m_axi_awprot   (axi_awprot),
            output  .m_axi_awuser   (axi_awuser),   // For consideration
            output  .m_axi_awvalid  (axi_awvalid),
            input   .m_axi_awready  (axi_awready),

            // Write data channel
            output  .m_axi_wdata    (axi_wdata),
            output  .m_axi_wstrb    (axi_wstrb),
            output  .m_axi_wlast    (axi_wlast),
            output  .m_axi_wuser    (axi_wuser),
            output  .m_axi_wvalid   (axi_wvalid),
            input   .m_axi_wready   (axi_wready),

            // Write response channel
            input   .m_axi_bid      (axi_bid),
            input   .m_axi_bresp    (axi_bresp),
            input   .m_axi_buser    (axi_buser),
            input   .m_axi_bvalid   (axi_bvalid),
            output  .m_axi_bready   (axi_bready)

        );


        modport m_read (

            // Global signals
            input   .m_axi_clock    (axi_clock),
            input   .m_axi_reset_n  (axi_reset_n),

            // Read address channel
            output  .m_axi_arid     (axi_arid),
            output  .m_axi_araddr   (axi_araddr),
            output  .m_axi_arlen    (axi_arlen),
            output  .m_axi_arsize   (axi_arsize),
            output  .m_axi_arburst  (axi_arburst),
            output  .m_axi_arlock   (axi_arlock),
            output  .m_axi_arprot   (axi_arprot),
            output  .m_axi_aruser   (axi_aruser),
            output  .m_axi_arvalid  (axi_arvalid),
            input   .m_axi_arready  (axi_arready),

            // Read data channel
            input   .m_axi_rid      (axi_rid),
            input   .m_axi_rdata    (axi_rdata),
            input   .m_axi_rresp    (axi_rresp),
            input   .m_axi_rlast    (axi_rlast),
            input   .m_axi_ruser    (axi_ruser),
            input   .m_axi_rvalid   (axi_rvalid),
            output  .m_axi_rready   (axi_rready)
            
        );


        modport s_outbound (

            // Global signals
            input   .s_axi_clock    (axi_clock),
            input   .s_axi_reset_n  (axi_reset_n),

            // Write address channel
            output  .s_axi_awready  (axi_awready),

            // Write data channel
            output  .s_axi_wready   (axi_wready),

            // Write response channel
            output  .s_axi_bid      (axi_bid),
            output  .s_axi_bresp    (axi_bresp),
            output  .s_axi_buser    (axi_buser),
            output  .s_axi_bvalid   (axi_bvalid),

            // Read address channel
            output  .s_axi_arready  (axi_arready),

            // Read data channel
            output  .s_axi_rid      (axi_rid),
            output  .s_axi_rdata    (axi_rdata),
            output  .s_axi_rresp    (axi_rresp),
            output  .s_axi_rlast    (axi_rlast),
            output  .s_axi_ruser    (axi_ruser),
            output  .s_axi_rvalid   (axi_rvalid)

        );


        modport s_inbound (

            // Write address channel
            input   .s_axi_awid     (axi_awid),
            input   .s_axi_awaddr   (axi_awaddr),
            input   .s_axi_awlen    (axi_awlen),
            input   .s_axi_awsize   (axi_awsize),
            input   .s_axi_awburst  (axi_awburst),
            input   .s_axi_awlock   (axi_awlock),
            input   .s_axi_awprot   (axi_awprot),
            input   .s_axi_awuser   (axi_awuser),
            input   .s_axi_awvalid  (axi_awvalid),
            input   .s_axi_awready  (axi_awready),

            // Write data channel
            input   .s_axi_wdata    (axi_wdata),
            input   .s_axi_wstrb    (axi_wstrb),
            input   .s_axi_wlast    (axi_wlast),
            input   .s_axi_wuser    (axi_wuser),
            input   .s_axi_wvalid   (axi_wvalid),
            input   .s_axi_wready   (axi_wready),

            // Write response channel
            input   .s_axi_bready   (axi_bready),

            // Read address channel
            input   .s_axi_arid     (axi_arid),
            input   .s_axi_araddr   (axi_araddr),
            input   .s_axi_arlen    (axi_arlen),
            input   .s_axi_arsize   (axi_arsize),
            input   .s_axi_arburst  (axi_arburst),
            input   .s_axi_arlock   (axi_arlock),
            input   .s_axi_arprot   (axi_arprot),
            input   .s_axi_aruser   (axi_aruser),
            input   .s_axi_arvalid  (axi_arvalid),
            input   .s_axi_arready  (axi_arready),

            // Read data channel
            input   .s_axi_rvalid   (axi_rvalid),
            input   .s_axi_rready   (axi_rready)

        );


endinterface //axi_if