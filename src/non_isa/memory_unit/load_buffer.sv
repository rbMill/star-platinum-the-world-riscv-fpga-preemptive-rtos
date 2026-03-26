module load_buffer #(
    parameter logic [7:0]   AXI_ID = 8'b0
) (
    axi_if  bus,

    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    // input   logic           if_stall,
    // input   logic           id_stall,
    // input   logic           id_flush,
    // input   logic   [31:0]  fetch_addr,
    // output  logic   [31:0]  fetch_data,
    // output  logic           fetch_valid,
    input   logic   [31:0]  load_addr,
    input   logic   [ 2:0]  load_size,
    input   logic           load_enable,
    output  logic   [63:0]  load_data,
    output  logic           load_ready
);

    // logic   [31:0]  fetch_buffer    [0:7];
    logic   [31:0]  mem_buffer      [0:7];

    logic   [31:0]  axi_rd_out      [0:7];

    logic   [31:0]  axi_rd_addr;
    logic           axi_rd_valid;
    logic   [ 2:0]  axi_rd_length;
    logic   [ 2:0]  axi_rd_size;
    logic   [31:0]  axi_addr_val;
    logic           axi_rd_done;

    // logic   [31:0]  loaded_addr;
    // logic   [31:0]  base_addr;
    // logic   [ 2:0]  offset;


    logic   [63:0]  data_format;


    axi_read_top #(
        .AXI_ID (AXI_ID)
    ) axi_rd (.*);


    // always_comb begin : control_signals_update
    //     base_addr = {fetch_addr[31:5], 5'b0};
    //     offset = fetch_addr[4:2];
    //     fetch_valid = (loaded_addr == base_addr);
    // end


    always_comb begin : data_format_update
        casez (load_size)
            3'b000 : case (load_addr[1:0])
                2'b00  : data_format = {32'b0, {24{axi_rd_out[0][ 7]}}, axi_rd_out[0][ 7: 0]};
                2'b01  : data_format = {32'b0, {24{axi_rd_out[0][15]}}, axi_rd_out[0][15: 8]};
                2'b10  : data_format = {32'b0, {24{axi_rd_out[0][23]}}, axi_rd_out[0][23:16]};
                2'b11  : data_format = {32'b0, {24{axi_rd_out[0][31]}}, axi_rd_out[0][31:24]};
                default: data_format = 64'bX;
            endcase

            3'b001 : case (load_addr[1:0])
                2'b00  : data_format = {32'b0, {16{axi_rd_out[0][15]}}, axi_rd_out[0][15: 0]};
                2'b10  : data_format = {32'b0, {16{axi_rd_out[0][31]}}, axi_rd_out[0][31:16]};
                default: data_format = 64'bX;
            endcase

            3'b01z : data_format = {32'b0, axi_rd_out[0]};

            3'b100 : case (load_addr[1:0])
                2'b00  : data_format = {56'b0, axi_rd_out[0][ 7: 0]};
                2'b01  : data_format = {56'b0, axi_rd_out[0][15: 8]};
                2'b10  : data_format = {56'b0, axi_rd_out[0][23:16]};
                2'b11  : data_format = {56'b0, axi_rd_out[0][31:24]};
                default: data_format = 64'bX;
            endcase

            3'b101 : case (load_addr[1:0])
                2'b00  : data_format = {56'b0, axi_rd_out[0][15: 0]};
                2'b10  : data_format = {56'b0, axi_rd_out[0][31:16]};
                default: data_format = 64'bX;
            endcase

            3'b110 : data_format = {axi_rd_out[0][31], 3'b0, axi_rd_out[0][30:0], 29'b0};
            3'b111 : data_format = {axi_rd_out[1], axi_rd_out[0]};

            default: data_format = 64'bX;
        endcase
    end


    // always_ff @( posedge clock ) begin : fetch_data_update
    //     if (~reset_n)
    //         fetch_data <= 32'h0000_0013;
    //     else if (id_stall)
    //         fetch_data <= fetch_data;
    //     else if (id_flush)
    //         fetch_data <= 32'h0000_0013;
    //     else if (loaded_addr == base_addr)
    //         fetch_data <= fetch_buffer[offset];
    // end


    // always_ff @( posedge clock ) begin : fetch_buffer_update
    //     if ((base_addr == axi_rd_addr) & axi_rd_done)
    //         fetch_buffer <= axi_rd_out;
    // end


    always_ff @( posedge clock ) begin : load_data_update
        if (~reset_n)
            load_data <= 64'b0;
        else if (axi_rd_done & (load_addr == axi_rd_addr))
            load_data <= data_format;
    end


    always_ff @( posedge clock ) begin : load_ready_update
        if (~reset_n)
            load_ready <= 1'b0;
        else if (~mm_stall)
            load_ready <= 1'b0;
        else if (axi_rd_done & (load_addr == axi_addr_val))
            load_ready <= 1'b1;
    end


    always_ff @(  posedge clock ) begin : axi_rd_addr_update
        if (~reset_n)
            axi_rd_addr <= 32'b0;
        // else if (base_addr != loaded_addr)
        //     axi_rd_addr <= axi_rd_done ? load_addr : base_addr;
        else if (load_enable)
            axi_rd_addr <= load_addr;
    end


    always_ff @( posedge clock ) begin : axi_rd_valid_update
        if (~reset_n)
            axi_rd_valid <= 1'b0;
        // else if (axi_rd_done)
        //     axi_rd_valid <= 1'b0;
        // else if (base_addr != loaded_addr)
        //     axi_rd_valid <= 1'b1;
        else if (load_ready)
            axi_rd_valid <= 1'b0;
        else if (load_enable)
            axi_rd_valid <= 1'b1;
    end


    always_ff @( posedge clock ) begin : axi_rd_length_update
        if (~reset_n)
            axi_rd_length <= 3'b0;
        // else if (axi_rd_done & load_enable)
        //     axi_rd_length <= 3'h0;
        else if (load_enable /*& (load_addr != axi_rd_addr)*/)
            axi_rd_length <= (load_size == 3'b111) ? 3'h1 : 3'h0;
    end


    always_ff @( posedge clock ) begin : axi_rd_size_update
        if (~reset_n)
            axi_rd_size <= 3'b0;
        // else if (base_addr != loaded_addr)
        //     axi_rd_size <= 3'h2;
        else if (load_enable)
            axi_rd_size <= (load_size ==? 3'b11z) ? 3'b010 : {1'b0, load_size[1:0]};
    end


    // always_ff @( posedge clock ) begin : loaded_addr_update
    //     if (~reset_n)
    //         loaded_addr <= 32'hFF_FF_FF_FF;
    //     else if ((base_addr == axi_rd_addr) & (base_addr != loaded_addr) & axi_rd_done)
    //         loaded_addr <= base_addr;
    // end

    
endmodule