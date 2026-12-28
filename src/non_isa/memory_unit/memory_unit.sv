module memory_unit #(
    parameter logic [7:0] AXI_ID = 0
) (

    // Memory-facing I/O
    axi_if  bus,

    // Core-facing I/O
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           mm_flush,
    input   logic           load_enable,
    input   logic           store_enable,
    input   logic           fence_enable,
    input   logic   [ 2:0]  size,
    input   logic   [31:0]  address,
    input   logic           ex_atomic,
    input   logic   [ 3:0]  ex_atomic_op,
    input   logic   [63:0]  store_data,
    output  logic   [63:0]  load_data,
    output  logic           mmu_ready
);

    logic   [31:0]  address_buffer;
    logic   [63:0]  store_data_buffer;
    logic   [ 2:0]  size_buffer;
    logic           load_enable_buffer;
    logic           store_enable_buffer;
    logic           fence_enable_buffer0;
    logic           fence_enable_buffer1;

    logic store_ready;
    logic load_ready;

    logic atomic;
    logic [3:0] atomic_op;
    logic atomic_fail;

    logic axi_wr_done;
    logic [31:0] axi_wr_addr;
    logic [31:0] axi_wr_data;

    logic [63:0] load_block_data;


    store_buffer #(
        .AXI_ID (AXI_ID)
    ) store_block (
        .*,
        .store_enable   (store_enable_buffer),
        .address        (address_buffer),
        .data           (store_data_buffer),
        .size           (size_buffer)
    );


    load_buffer #(
        .AXI_ID (AXI_ID)
    ) load_block (
        .*,
        .atomic_data    (store_data_buffer),
        .load_enable    (load_enable_buffer),
        .load_addr      (address_buffer),
        .load_size      (size_buffer),
        .load_data      (load_block_data)   
    );


    always_comb begin : load_data_set
        load_data = (atomic & store_enable_buffer) ? {63'b0, atomic_fail} : load_block_data;     // sc.w returns 0 or 1
    end

    always_comb begin : ready_update
        mmu_ready = (~fence_enable_buffer0 | (fence_enable_buffer0 & fence_enable_buffer1)) & (~load_enable_buffer | load_ready) & (~store_enable_buffer | store_ready);
    end
    
    always_ff @( posedge clock ) begin : address_update
        if (~reset_n)
            address_buffer <= 32'b0;
        else if (mm_stall)
            address_buffer <= address_buffer;
        else if (mm_flush)
            address_buffer <= 32'b0;
        else if (mmu_ready)
            address_buffer <= address;
    end


    always_ff @( posedge clock ) begin : store_data_update
        if (~reset_n)
            store_data_buffer <= 64'b0;
        else if (mm_stall)
            store_data_buffer <= store_data_buffer;
        else if (mm_flush)
            store_data_buffer <= 64'b0;
        else if (mmu_ready)
            store_data_buffer <= store_data;
    end


    always_ff @( posedge clock ) begin : size_update
        if (~reset_n)
            size_buffer <= 3'b0;
        else if (mm_stall)
            size_buffer <= size_buffer;
        else if (mm_flush)
            size_buffer <= 3'b0;
        else if (mmu_ready)
            size_buffer <= size;
    end


    always_ff @( posedge clock ) begin : store_enable_update
        if (~reset_n)
            store_enable_buffer <= 1'b0;
        else if (mm_stall)
            store_enable_buffer <= store_enable_buffer;
        else if (mm_flush)
            store_enable_buffer <= 1'b0;
        else if (mmu_ready)
            store_enable_buffer <= store_enable;
    end


    always_ff @( posedge clock ) begin : load_enable_update
        if (~reset_n)
            load_enable_buffer <= 1'b0;
        else if (mm_stall)
            load_enable_buffer <= load_enable_buffer;
        else if (mm_flush)
            load_enable_buffer <= 1'b0;
        else if (mmu_ready)
            load_enable_buffer <= load_enable;
    end


    always_ff @( posedge clock ) begin : atomic_update
        if (~reset_n)
            atomic <= 1'b0;
        else if (mm_stall)
            atomic <= atomic;
        else if (mm_flush)
            atomic <= 1'b0;
        else if (mmu_ready)
            atomic <= ex_atomic;
    end


    always_ff @( posedge clock ) begin : atomic_op_update
        if (~reset_n)
            atomic_op <= 4'b0;
        else if (mm_stall)
            atomic_op <= atomic_op;
        else if (mm_flush)
            atomic_op <= 4'b0;
        else if (mmu_ready)
            atomic_op <= ex_atomic_op;
    end


    always_ff @( posedge clock ) begin : fence_enable_update
        if (~reset_n)
            fence_enable_buffer0 <= 1'b0;
        else if (mm_stall)
            fence_enable_buffer0 <= fence_enable_buffer0;
        else if (mm_flush)
            fence_enable_buffer0 <= 1'b0;
        else if (mmu_ready)
            fence_enable_buffer0 <= fence_enable;
    end


    always_ff @( posedge clock ) begin : fence_buffer_update
        if (~reset_n)
            fence_enable_buffer1 <= 1'b0;
        else
            fence_enable_buffer1 <= fence_enable_buffer0;
    end

    
endmodule