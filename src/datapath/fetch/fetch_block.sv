module fetch_block #(
    parameter AXI_ID_WIDTH     = 8,
    parameter AXI_ADDR_WIDTH   = 32,
    parameter AXI_DATA_WIDTH   = 32,
    parameter AXI_USER_WIDTH   = 32,

    parameter AXI_ID = 0
) (
    axi_if  bus,

    input   logic           clock,
    input   logic           reset_n,
    input   logic           id_stall,
    input   logic           id_flush,
    input   logic   [31:0]  fetch_addr,
    output  logic   [31:0]  fetch_data,
    output  logic           fetch_valid
);

    localparam MAX_BURST_LENGTH = 8;

    logic   [31:0]  fetch_buffer_h  [0:MAX_BURST_LENGTH-1];
    logic   [31:0]  fetch_buffer_l  [0:MAX_BURST_LENGTH-1];
    logic   [31:0]  read_data       [0:MAX_BURST_LENGTH-1];

    logic   [31:0]  start_address;
    logic           read_enable;
    // logic   [ 2:0]  axi_rd_length;
    // logic   [ 2:0]  axi_rd_size;
    logic   [31:0]  read_addr;
    logic           read_valid;

    logic   [31:0]  loaded_addr_l;
    logic   [31:0]  loaded_addr_h;
    logic   [31:0]  base_addr;
    logic   [ 2:0]  offset;


    axi_read_top #(
        .AXI_ID_WIDTH   (AXI_ID_WIDTH),
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH),
        .AXI_DATA_WIDTH (AXI_DATA_WIDTH),
        .AXI_USER_WIDTH (AXI_USER_WIDTH),
        .MAX_BURST_LENGTH(MAX_BURST_LENGTH),
        .AXI_ID         (AXI_ID)
    ) axi_read (
        .*,
        .length (8'h7),
        .size   (3'h2),
        .read_ready (),
        .read_error (),
        .read_ack   (1'b1),
        .axi_clock  (bus.axi_clock),
        .axi_reset_n(bus.axi_reset_n),
        .axi_arid   (bus.axi_arid),
        .axi_araddr (bus.axi_araddr),
        .axi_arlen  (bus.axi_arlen),
        .axi_arsize (bus.axi_arsize),
        .axi_arburst(bus.axi_arburst),
        .axi_arlock (bus.axi_arlock),
        .axi_arprot (bus.axi_arprot),
        .axi_aruser (bus.axi_aruser),
        .axi_arvalid(bus.axi_arvalid),
        .axi_arready(bus.axi_arready),
        .axi_rid    (bus.axi_rid),
        .axi_rdata  (bus.axi_rdata),
        .axi_rresp  (bus.axi_rresp),
        .axi_rlast  (bus.axi_rlast),
        .axi_rvalid (bus.axi_rvalid),
        .axi_rready (bus.axi_rready)
    );


    always_comb begin : control_signals_update
        base_addr = {fetch_addr[31:5], 5'b0};
        offset = fetch_addr[4:2];
        fetch_valid = (loaded_addr_l == base_addr);
    end


    always_ff @( posedge clock ) begin : loaded_addr_lower_update
        if (~reset_n)
            loaded_addr_l <= 32'hFF_FF_FF_FF;
        else if (base_addr == loaded_addr_h)
            loaded_addr_l <= loaded_addr_h;
        else if (read_valid & (base_addr == read_addr))
            loaded_addr_l <= base_addr;
    end


    always_ff @( posedge clock ) begin : loaded_addr_upper_update
        if (~reset_n)
            loaded_addr_h <= 32'hFF_FF_FF_FF;
        else if (loaded_addr_l == (base_addr + 32'h20))
            loaded_addr_h <= loaded_addr_l;
        else if (read_valid & ((base_addr + 32'h20) == read_addr))
            loaded_addr_h <= base_addr + 32'h20;
    end


    always_ff @( posedge clock ) begin : fetch_data_update
        if (~reset_n)
            fetch_data <= 32'h0000_0013;
        else if (id_stall)
            fetch_data <= fetch_data;
        else if (id_flush)
            fetch_data <= 32'h0000_0013;
        else
            fetch_data <= fetch_buffer_l[offset];
    end


    always_ff @( posedge clock ) begin : fetch_buffer_l_update
        if (base_addr == loaded_addr_h)
            fetch_buffer_l <= fetch_buffer_h;
        else if ((base_addr == read_addr) & read_valid)
            fetch_buffer_l <= read_data;
    end


    always_ff @( posedge clock ) begin : fetch_buffer_h_update
        if (((base_addr + 32'h20) == loaded_addr_l))
            fetch_buffer_h <= fetch_buffer_l;
        if (((base_addr + 32'h20) == read_addr) & read_valid)
            fetch_buffer_h <= read_data;
    end


    always_ff @( posedge clock ) begin : axi_rd_addr_update
        if (~reset_n)
            start_address <= 32'b0;
        else if (read_valid)
            start_address <= (base_addr == read_addr) ? base_addr + 32'h20 : base_addr;
        else if (base_addr != loaded_addr_l)
            start_address <= base_addr;
        else if ((base_addr + 32'h20) != loaded_addr_h)
            start_address <= base_addr + 32'h20;
    end


    always_ff @( posedge clock ) begin : axi_rd_valid_update
        if (~reset_n)
            read_enable <= 1'b0;
        else if (base_addr != loaded_addr_l)
            read_enable <= 1'b1;
        else if ((base_addr + 32'h20) != loaded_addr_h)
            read_enable <= 1'b1;
        else
            read_enable <= 1'b0;
    end


    // always_ff @( posedge clock ) begin : axi_rd_length_update
    //     if (~reset_n)
    //         axi_rd_length <= 3'h7;
    // end


    // always_ff @( posedge clock ) begin : axi_rd_size_update
    //     if (~reset_n)
    //         axi_rd_size <= 3'h2;
    // end


    always_comb begin : axi_bus_write_set
        bus.axi_awvalid = 1'b0;
        bus.axi_awaddr = 32'b0;
        bus.axi_wvalid = 1'b0;
        bus.axi_bready = 1'b0;
    end


endmodule