
  

module clint_top #(
    parameter int unsigned ADDR_WIDTH = 32,
    parameter int unsigned DATA_WIDTH = 32,
    parameter int unsigned NR_CORES   = 1      // Number of HARTs/Cores
)(
    input  logic                   clk_i,
    input  logic                   rst_ni,
    // input  logic                   rtc_i,      // Real-time clock (usually 32.768kHz)

    // APB Slave Interface (From Microprocessor)
    input  logic [ADDR_WIDTH-1:0]  paddr_i,
    input  logic                   psel_i,
    input  logic                   penable_i,
    input  logic                   pwrite_i,
    input  logic [DATA_WIDTH-1:0]  pwdata_i,
    output logic [DATA_WIDTH-1:0]  prdata_o,
    output logic                   pready_o,
    output logic                   pslverr_o,

    // Interrupts (To Microprocessor Cores)
    output logic [NR_CORES-1:0]    msip_o,     // Software Interrupts
    output logic [NR_CORES-1:0]    mtip_o,      // Timer Interrupts
    output logic [63:0]            mtime_o       // External Interrupts (not used in CLINT, but reserved)
);

    // 1. Declare the Internal Interface
    // This matches the "REG_BUS" type expected by your apb_to_reg module
    REG_BUS #(
        .ADDR_WIDTH ( ADDR_WIDTH ),
        .DATA_WIDTH ( DATA_WIDTH )
    ) clint_bus (clk_i);

    // 2. Instantiate the Adapter (The Bridge)
    // This converts your APB pins into the "clint_bus" bundle
    apb_to_reg i_apb_to_reg (
        .clk_i     ( clk_i     ),
        .rst_ni    ( rst_ni    ),
        .paddr_i   ( paddr_i   ),
        .psel_i    ( psel_i    ),
        .penable_i ( penable_i ),
        .pwrite_i  ( pwrite_i  ),
        .pwdata_i  ( pwdata_i  ),
        .prdata_o  ( prdata_o  ),
        .pready_o  ( pready_o  ),
        .pslverr_o ( pslverr_o ),
        .reg_o     ( clint_bus.out ) // Connect to the bundle
    );

    clint_reg_pkg::reg_req_t reg_req;
    clint_reg_pkg::reg_rsp_t reg_rsp;

    assign reg_req.addr = clint_bus.addr;
    assign reg_req.write = clint_bus.write;
    assign reg_req.wdata = clint_bus.wdata;
    assign reg_req.wstrb = clint_bus.wstrb;
    assign reg_req.valid = clint_bus.valid;

    assign clint_bus.rdata = reg_rsp.rdata;
    assign clint_bus.ready = reg_rsp.ready;
    assign clint_bus.error = reg_rsp.error;

    // 3. Instantiate the CLINT
    // We "unwrap" the bundle here to map signals to the CLINT ports
    clint #(
        .reg_req_t ( clint_reg_pkg::reg_req_t ),
        .reg_rsp_t ( clint_reg_pkg::reg_rsp_t )
    ) i_clint (
        .clk_i       ( clk_i   ),
        .rst_ni      ( rst_ni  ),
        // .rtc_i       ( rtc_i   ),
        .testmode_i  ( 1'b0    ),
        // Mapping the Interface signals to the CLINT's struct-like inputs
        .reg_req_i   ( reg_req ),
        .reg_rsp_o   ( reg_rsp ),
        .ipi_o       ( msip_o  ),
        .timer_irq_o ( mtip_o  ),
        .mtime_q     ( mtime_o )
    );

endmodule