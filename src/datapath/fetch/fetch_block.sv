module fetch_block #(
    parameter logic [7:0]   AXI_ID = 8'b0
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

    logic   [31:0]  fetch_buffer_h    [0:7];
    logic   [31:0]  fetch_buffer_l    [0:7];
    logic   [31:0]  axi_rd_out      [0:7];

    logic   [31:0]  axi_rd_addr;
    logic           axi_rd_valid;
    logic   [ 2:0]  axi_rd_length;
    logic   [ 2:0]  axi_rd_size;
    logic   [31:0]  axi_addr_val;
    logic           axi_rd_done;

    logic   [31:0]  loaded_addr_l;
    logic   [31:0]  loaded_addr_h;
    logic   [31:0]  base_addr;
    logic   [ 2:0]  offset;


    axi_read_top #(
        .AXI_ID (AXI_ID)
    ) axi_read (.*);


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
        else if (axi_rd_done & (base_addr == axi_addr_val))
            loaded_addr_l <= base_addr;
    end


    always_ff @( posedge clock ) begin : loaded_addr_upper_update
        if (~reset_n)
            loaded_addr_h <= 32'hFF_FF_FF_FF;
        else if (loaded_addr_l == (base_addr + 32'h20))
            loaded_addr_h <= loaded_addr_l;
        else if (axi_rd_done & ((base_addr + 32'h20) == axi_addr_val))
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
        else if ((base_addr == axi_addr_val) & axi_rd_done)
            fetch_buffer_l <= axi_rd_out;
    end


    always_ff @( posedge clock ) begin : fetch_buffer_h_update
        if (((base_addr + 32'h20) == loaded_addr_l))
            fetch_buffer_h <= fetch_buffer_l;
        if (((base_addr + 32'h20) == axi_addr_val) & axi_rd_done)
            fetch_buffer_h <= axi_rd_out;
    end


    always_ff @( posedge clock ) begin : axi_rd_addr_update
        if (~reset_n)
            axi_rd_addr <= 32'b0;
        else if (axi_rd_done)
            axi_rd_addr <= (base_addr == axi_addr_val) ? base_addr + 32'h20 : base_addr;
        else if (base_addr != loaded_addr_l)
            axi_rd_addr <= base_addr;
        else if ((base_addr + 32'h20) != loaded_addr_h)
            axi_rd_addr <= base_addr + 32'h20;
    end


    always_ff @( posedge clock ) begin : axi_rd_valid_update
        if (~reset_n)
            axi_rd_valid <= 1'b0;
        else if (base_addr != loaded_addr_l)
            axi_rd_valid <= 1'b1;
        else if ((base_addr + 32'h20) != loaded_addr_h)
            axi_rd_valid <= 1'b1;
        else
            axi_rd_valid <= 1'b0;
    end


    always_ff @( posedge clock ) begin : axi_rd_length_update
        if (~reset_n)
            axi_rd_length <= 3'h7;
    end


    always_ff @( posedge clock ) begin : axi_rd_size_update
        if (~reset_n)
            axi_rd_size <= 3'h2;
    end


    always_comb begin : axi_bus_write_set
        bus.axi_awvalid = 1'b0;
        bus.axi_awaddr = 32'b0;
        bus.axi_wvalid = 1'b0;
        bus.axi_bready = 1'b0;
    end


endmodule