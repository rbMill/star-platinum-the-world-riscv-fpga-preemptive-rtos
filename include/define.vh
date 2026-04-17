`ifndef DEFINE_IF

    `define DEFINE_IF

    `define TOP_AXI_IF(x) \
        logic	[31:0]	s``x``_axi_araddr;	\
        logic	[ 1:0]	s``x``_axi_arburst;	\
        logic	[ 7:0]	s``x``_axi_arid;	\
        logic	[ 7:0]	s``x``_axi_arlen;	\
        logic			s``x``_axi_arlock;	\
        logic	[ 2:0]	s``x``_axi_arprot;	\
        logic			s``x``_axi_arready;	\
        logic	[ 2:0]	s``x``_axi_arsize;	\
        logic	[35:0]	s``x``_axi_aruser;	\
        logic			s``x``_axi_arvalid;	\
        logic	[31:0]	s``x``_axi_awaddr;	\
        logic	[ 1:0]	s``x``_axi_awburst;	\
        logic	[ 7:0]	s``x``_axi_awid;	\
        logic	[ 7:0]	s``x``_axi_awlen;	\
        logic			s``x``_axi_awlock;	\
        logic	[ 2:0]	s``x``_axi_awprot;	\
        logic			s``x``_axi_awready;	\
        logic	[ 2:0]	s``x``_axi_awsize;	\
        logic			s``x``_axi_awvalid;	\
        logic	[ 7:0]	s``x``_axi_bid;		\
        logic			s``x``_axi_bready;	\
        logic	[ 1:0]	s``x``_axi_bresp;	\
        logic			s``x``_axi_bvalid;	\
        logic	[31:0]	s``x``_axi_rdata;	\
        logic	[ 7:0]	s``x``_axi_rid;		\
        logic			s``x``_axi_rlast;	\
        logic			s``x``_axi_rready;	\
        logic	[ 1:0]	s``x``_axi_rresp;	\
        logic			s``x``_axi_rvalid;	\
        logic	[31:0]	s``x``_axi_wdata;	\
        logic			s``x``_axi_wlast;	\
        logic			s``x``_axi_wready;	\
        logic	[ 3:0]	s``x``_axi_wstrb;	\
        logic			s``x``_axi_wvalid;

    `define RD_MASTER_AXI_OUT_IF(x) \
        output  logic	[31:0]	s``x``_axi_araddr,	\
        output  logic	[ 1:0]	s``x``_axi_arburst,	\
        output  logic	[ 7:0]	s``x``_axi_arid,	\
        output  logic	[ 7:0]	s``x``_axi_arlen,	\
        output  logic			s``x``_axi_arlock,	\
        output  logic	[ 2:0]	s``x``_axi_arprot,	\
        output  logic	[ 2:0]	s``x``_axi_arsize,	\
        output  logic	[35:0]	s``x``_axi_aruser,	\
        output  logic			s``x``_axi_arvalid,	\
        output  logic			s``x``_axi_rready

    `define RD_MASTER_AXI_IN_IF(x) \
        input   logic			s``x``_axi_arready,	\
        input   logic	[31:0]	s``x``_axi_rdata,	\
        input   logic	[ 7:0]	s``x``_axi_rid,		\
        input   logic			s``x``_axi_rlast,	\
        input   logic	[ 1:0]	s``x``_axi_rresp,	\
        input   logic			s``x``_axi_rvalid

    `define WR_MASTER_AXI_OUT_IF(x) \
        output  logic	[31:0]	s``x``_axi_awaddr,	\
        output  logic	[ 1:0]	s``x``_axi_awburst,	\
        output  logic	[ 7:0]	s``x``_axi_awid,	\
        output  logic	[ 7:0]	s``x``_axi_awlen,	\
        output  logic			s``x``_axi_awlock,	\
        output  logic	[ 2:0]	s``x``_axi_awprot,	\
        output  logic	[ 2:0]	s``x``_axi_awsize,	\
        output  logic			s``x``_axi_awvalid,	\
        output  logic			s``x``_axi_bready,	\
        output  logic	[31:0]	s``x``_axi_wdata,	\
        output  logic			s``x``_axi_wlast,	\
        output  logic	[ 3:0]	s``x``_axi_wstrb,	\
        output  logic			s``x``_axi_wvalid

    `define WR_MASTER_AXI_IN_IF(x) \
        input   logic			s``x``_axi_awready,	\
        input   logic	[ 7:0]	s``x``_axi_bid,		\
        input   logic	[ 1:0]	s``x``_axi_bresp,	\
        input   logic			s``x``_axi_bvalid,	\
        input   logic			s``x``_axi_wready

    `define RD_SLAVE_AXI_IN_IF(x) \
        input   logic	[31:0]	s``x``_axi_araddr,	\
        input   logic	[ 1:0]	s``x``_axi_arburst,	\
        input   logic	[ 7:0]	s``x``_axi_arid,	\
        input   logic	[ 7:0]	s``x``_axi_arlen,	\
        input   logic			s``x``_axi_arlock,	\
        input   logic	[ 2:0]	s``x``_axi_arprot,	\
        input   logic	[ 2:0]	s``x``_axi_arsize,	\
        input   logic	[35:0]	s``x``_axi_aruser,	\
        input   logic			s``x``_axi_arvalid,	\
        input   logic			s``x``_axi_rready

    `define RD_SLAVE_AXI_OUT_IF(x) \
        output  logic			s``x``_axi_arready,	\
        output  logic	[31:0]	s``x``_axi_rdata,	\
        output  logic	[ 7:0]	s``x``_axi_rid,		\
        output  logic			s``x``_axi_rlast,	\
        output  logic	[ 1:0]	s``x``_axi_rresp,	\
        output  logic			s``x``_axi_rvalid

    `define WR_SLAVE_AXI_IN_IF(x) \
        input   logic	[31:0]	s``x``_axi_awaddr,	\
        input   logic	[ 1:0]	s``x``_axi_awburst,	\
        input   logic	[ 7:0]	s``x``_axi_awid,	\
        input   logic	[ 7:0]	s``x``_axi_awlen,	\
        input   logic			s``x``_axi_awlock,	\
        input   logic	[ 2:0]	s``x``_axi_awprot,	\
        input   logic	[ 2:0]	s``x``_axi_awsize,	\
        input   logic			s``x``_axi_awvalid,	\
        input   logic			s``x``_axi_bready,	\
        input   logic	[31:0]	s``x``_axi_wdata,	\
        input   logic			s``x``_axi_wlast,	\
        input   logic	[ 3:0]	s``x``_axi_wstrb,	\
        input   logic			s``x``_axi_wvalid

    `define WR_SLAVE_AXI_OUT_IF(x) \
        output  logic			s``x``_axi_awready,	\
        output  logic	[ 7:0]	s``x``_axi_bid,		\
        output  logic	[ 1:0]	s``x``_axi_bresp,	\
        output  logic			s``x``_axi_bvalid,	\
        output  logic			s``x``_axi_wready,	\

    `define ASSIGN_OUTPUT_PORT(y, x) assign s``y``_``x = bus``y``.``x``;
    `define ASSIGN_INPUT_PORT(y, x) assign bus``y``.``x = s``y``_``x``;

    `define ASSIGN_PORT(y,x) .s``y``_``x (s``y``_``x``)

    `define BUS_ASSIGN(y) \
        `ASSIGN_OUTPUT_PORT(``y, axi_araddr)     \
        `ASSIGN_OUTPUT_PORT(``y, axi_arburst)    \
        `ASSIGN_OUTPUT_PORT(``y, axi_arid)       \
        `ASSIGN_OUTPUT_PORT(``y, axi_arlen)      \
        `ASSIGN_OUTPUT_PORT(``y, axi_arlock)     \
        `ASSIGN_OUTPUT_PORT(``y, axi_arprot)     \
        `ASSIGN_INPUT_PORT(``y, axi_arready)     \
        `ASSIGN_OUTPUT_PORT(``y, axi_arsize)     \
        `ASSIGN_OUTPUT_PORT(``y, axi_aruser)     \
        `ASSIGN_OUTPUT_PORT(``y, axi_arvalid)    \
        `ASSIGN_OUTPUT_PORT(``y, axi_awaddr)     \
        `ASSIGN_OUTPUT_PORT(``y, axi_awburst)    \
        `ASSIGN_OUTPUT_PORT(``y, axi_awid)       \
        `ASSIGN_OUTPUT_PORT(``y, axi_awlen)      \
        `ASSIGN_OUTPUT_PORT(``y, axi_awlock)     \
        `ASSIGN_OUTPUT_PORT(``y, axi_awprot)     \
        `ASSIGN_INPUT_PORT(``y, axi_awready)     \
        `ASSIGN_OUTPUT_PORT(``y, axi_awsize)     \
        `ASSIGN_OUTPUT_PORT(``y, axi_awvalid)    \
        `ASSIGN_INPUT_PORT(``y, axi_bid)         \
        `ASSIGN_OUTPUT_PORT(``y, axi_bready)     \
        `ASSIGN_INPUT_PORT(``y, axi_bresp)       \
        `ASSIGN_INPUT_PORT(``y, axi_bvalid)      \
        `ASSIGN_INPUT_PORT(``y, axi_rdata)       \
        `ASSIGN_INPUT_PORT(``y, axi_rid)         \
        `ASSIGN_INPUT_PORT(``y, axi_rlast)       \
        `ASSIGN_OUTPUT_PORT(``y, axi_rready)     \
        `ASSIGN_INPUT_PORT(``y, axi_rresp)       \
        `ASSIGN_INPUT_PORT(``y, axi_rvalid)      \
        `ASSIGN_OUTPUT_PORT(``y, axi_wdata)      \
        `ASSIGN_OUTPUT_PORT(``y, axi_wlast)      \
        `ASSIGN_INPUT_PORT(``y, axi_wready)      \
        `ASSIGN_OUTPUT_PORT(``y, axi_wstrb)      \
        `ASSIGN_OUTPUT_PORT(``y, axi_wvalid)

    `define ASSIGN_TOP_PORTS(y) \
        `ASSIGN_PORT(``y,axi_araddr),   \
		`ASSIGN_PORT(``y,axi_arburst),  \
		`ASSIGN_PORT(``y,axi_arid),     \
		`ASSIGN_PORT(``y,axi_arlen),    \
		`ASSIGN_PORT(``y,axi_arlock),   \
		`ASSIGN_PORT(``y,axi_arprot),   \
		`ASSIGN_PORT(``y,axi_arready),  \
		`ASSIGN_PORT(``y,axi_arsize),   \
		`ASSIGN_PORT(``y,axi_aruser),   \
		`ASSIGN_PORT(``y,axi_arvalid),  \
		`ASSIGN_PORT(``y,axi_awaddr),   \
		`ASSIGN_PORT(``y,axi_awburst),  \
		`ASSIGN_PORT(``y,axi_awid),     \
		`ASSIGN_PORT(``y,axi_awlen),    \
		`ASSIGN_PORT(``y,axi_awlock),   \
		`ASSIGN_PORT(``y,axi_awprot),   \
		`ASSIGN_PORT(``y,axi_awready),  \
		`ASSIGN_PORT(``y,axi_awsize),   \
		`ASSIGN_PORT(``y,axi_awvalid),  \
		`ASSIGN_PORT(``y,axi_bid),      \
		`ASSIGN_PORT(``y,axi_bready),   \
		`ASSIGN_PORT(``y,axi_bresp),    \
		`ASSIGN_PORT(``y,axi_bvalid),   \
		`ASSIGN_PORT(``y,axi_rdata),    \
		`ASSIGN_PORT(``y,axi_rid),      \
		`ASSIGN_PORT(``y,axi_rlast),    \
		`ASSIGN_PORT(``y,axi_rready),   \
		`ASSIGN_PORT(``y,axi_rresp),    \
		`ASSIGN_PORT(``y,axi_rvalid),   \
		`ASSIGN_PORT(``y,axi_wdata),    \
		`ASSIGN_PORT(``y,axi_wlast),    \
		`ASSIGN_PORT(``y,axi_wready),   \
		`ASSIGN_PORT(``y,axi_wstrb),    \
		`ASSIGN_PORT(``y,axi_wvalid)



`endif