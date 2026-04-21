module load_buffer #(
    parameter AXI_ID_WIDTH     = 8,
    parameter AXI_ADDR_WIDTH   = 32,
    parameter AXI_DATA_WIDTH   = 32,
    parameter AXI_USER_WIDTH   = 37,

    parameter AXI_ID = 0
) (
    axi_if  bus,

    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           ex_atomic,
    input   logic   [ 3:0]  ex_atomic_op,
    input   logic   [31:0]  atomic_data,
    input   logic   [31:0]  load_addr,
    input   logic   [ 2:0]  load_size,
    input   logic           load_enable,
    output  logic   [63:0]  load_data,
    output  logic           load_ready
);

    localparam MAX_BURST_LENGTH = 2;

    logic   [AXI_DATA_WIDTH-1:0]    read_data   [0:MAX_BURST_LENGTH-1];

    logic   [AXI_ADDR_WIDTH-1:0]    start_address;
    logic                  [7:0]    length;
    logic                  [2:0]    size;


    axi_read_top #(
        .AXI_ID_WIDTH   (AXI_ID_WIDTH),
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH),
        .AXI_DATA_WIDTH (AXI_DATA_WIDTH),
        .AXI_USER_WIDTH (AXI_USER_WIDTH),
        .MAX_BURST_LENGTH(MAX_BURST_LENGTH),
        .AXI_ID         (AXI_ID)
    ) axi_read (
        .*,
        .start_address  (load_addr),
        .read_enable    (load_enable),
        .read_ready     (),
        .read_error     (),
        .read_addr      (),
        .read_valid     (load_ready),
        .read_ack       (~mm_stall),
        .atomic         (ex_atomic),
        .atomic_op      (ex_atomic_op),
        .axi_clock      (bus.axi_clock),
        .axi_reset_n    (bus.axi_reset_n),
        .axi_arid       (bus.axi_arid),
        .axi_araddr     (bus.axi_araddr),
        .axi_arlen      (bus.axi_arlen),
        .axi_arsize     (bus.axi_arsize),
        .axi_arburst    (bus.axi_arburst),
        .axi_arlock     (bus.axi_arlock),
        .axi_arprot     (bus.axi_arprot),
        .axi_aruser     (bus.axi_aruser),
        .axi_arvalid    (bus.axi_arvalid),
        .axi_arready    (bus.axi_arready),
        .axi_rid        (bus.axi_rid),
        .axi_rdata      (bus.axi_rdata),
        .axi_rresp      (bus.axi_rresp),
        .axi_rlast      (bus.axi_rlast),
        .axi_rvalid     (bus.axi_rvalid),
        .axi_rready     (bus.axi_rready)
    );

    always_comb begin : length_update
        length = 8'(&load_size);
    end


    always_comb begin : size_update
        if (&load_size)
            size = 3'b10;
        else
            size = {1'b0, load_size[1:0]};
    end


    always_comb begin : load_data_update
        casez (load_size)
            3'b000 : case (load_addr[1:0])
                2'b00  : load_data = {32'b0, {24{read_data[0][ 7]}}, read_data[0][ 7: 0]};
                2'b01  : load_data = {32'b0, {24{read_data[0][15]}}, read_data[0][15: 8]};
                2'b10  : load_data = {32'b0, {24{read_data[0][23]}}, read_data[0][23:16]};
                2'b11  : load_data = {32'b0, {24{read_data[0][31]}}, read_data[0][31:24]};
                default: load_data = 64'bX;
            endcase

            3'b001 : case (load_addr[1:0])
                2'b00  : load_data = {32'b0, {16{read_data[0][15]}}, read_data[0][15: 0]};
                2'b10  : load_data = {32'b0, {16{read_data[0][31]}}, read_data[0][31:16]};
                default: load_data = 64'bX;
            endcase

            3'b01z : load_data = {32'b0, read_data[0]};

            3'b100 : case (load_addr[1:0])
                2'b00  : load_data = {56'b0, read_data[0][ 7: 0]};
                2'b01  : load_data = {56'b0, read_data[0][15: 8]};
                2'b10  : load_data = {56'b0, read_data[0][23:16]};
                2'b11  : load_data = {56'b0, read_data[0][31:24]};
                default: load_data = 64'bX;
            endcase

            3'b101 : case (load_addr[1:0])
                2'b00  : load_data = {56'b0, read_data[0][15: 0]};
                2'b10  : load_data = {56'b0, read_data[0][31:16]};
                default: load_data = 64'bX;
            endcase

            3'b110 : load_data = {{32{1'b1}}, read_data[0]};
            3'b111 : load_data = {read_data[1], read_data[0]};

            default: load_data = 64'bX;
        endcase
    end

    
endmodule