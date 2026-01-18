module store_buffer (
    axi_if.master           bus,

    input   logic           clock,
    input   logic           reset_n,
    input   logic           store_enable,
    input   logic   [31:0]  address,
    input   logic   [63:0]  data,
    input   logic   [ 2:0]  size,
    output  logic           store_ready
);

    logic   [31:0]  axi_wr_addr;
    logic   [31:0]  axi_wr_data;
    logic   [ 1:0]  axi_wr_size;
    logic           axi_wr_done;

    typedef struct packed {
        logic   [ 1:0]  size;
        logic   [31:0]  address;
        logic   [31:0]  data;
        logic   [12:0]  age;
    } store_buffer_entry_t;

    store_buffer_entry_t store_queue [0:15];

    logic [ 3:0] queue_read_ptr;
    logic [ 3:0] queue_write_ptr;
    logic [ 3:0] next_read_ptr;
    logic [ 3:0] next_write_ptr;

    logic store_double;
    logic buffer_full;
    logic buffer_empty;

    logic [31:0] single_float;


    axi_write_top   memory_if   (.*, .axi_wr_valid (~buffer_empty));


    always_comb begin : single_float_update
        single_float = {data[63], data[59:29]};
    end


    always_comb begin : store_ready_update
        store_ready = ~buffer_full & (~(size == 3'b111) | store_double);
    end

    always_comb begin : next_ptr_update
        next_write_ptr = queue_write_ptr + 1'b1;
        next_read_ptr = queue_read_ptr + 1'b1;
    end


    always_ff @( posedge clock ) begin : buffer_empty_update
        if (~reset_n)
            buffer_empty <= 1'b1;
        else if (buffer_empty & (queue_read_ptr != queue_write_ptr))
            buffer_empty <= 1'b0;
        else if (axi_wr_done & ~(store_double | store_enable) & (next_read_ptr == queue_write_ptr))
            buffer_empty <= 1'b1;
    end


    always_ff @( posedge clock ) begin : buffer_full_update
        if (~reset_n)
            buffer_full <= 1'b0;
        else if (buffer_full & (queue_read_ptr != queue_write_ptr))
            buffer_full <= 1'b0;
        else if ((store_double | store_enable) & ~axi_wr_done & (next_write_ptr == queue_read_ptr))
            buffer_full <= 1'b1;
    end


    always_ff @( posedge clock ) begin : read_ptr_update
        if (~reset_n)
            queue_read_ptr <= 4'b0;
        else if (buffer_empty)
            queue_read_ptr <= queue_read_ptr;
        else if (axi_wr_done)
            queue_read_ptr <= next_read_ptr;
    end


    always_ff @( posedge clock ) begin : write_ptr_update
        if (~reset_n)
            queue_write_ptr <= 4'b0;
        else if (buffer_full)
            queue_write_ptr <= queue_write_ptr;
        else if (store_enable | store_double)
            queue_write_ptr <= next_write_ptr;
    end


    always_ff @( posedge clock ) begin : store_double_update
        if (~reset_n)
            store_double <= 1'b0;
        else if (~buffer_full & store_double)
            store_double <= 1'b0;
        else if (~buffer_full & store_enable & (size == 3'b111))
            store_double <= 1'b1;
    end

    
    generate
        for (genvar i = 0; i < 16; i++) begin
            
            always_ff @( posedge clock ) begin : entry_address_update
                if (~reset_n)
                    store_queue[i].address <= 32'b0;
                else if (~buffer_full & store_double & (queue_write_ptr == i))
                    store_queue[i].address <= address + 3'h4;
                else if (~buffer_full & store_enable & (queue_write_ptr == i))
                    store_queue[i].address <= address;
            end

            always_ff @( posedge clock ) begin : entry_data_update
                if (~reset_n)
                    store_queue[i].data <= 32'b0;
                else if (~buffer_full & store_double & (queue_write_ptr == i))
                    store_queue[i].data <= data[63:32];
                else if (~buffer_full & store_enable & (queue_write_ptr == i))
                    store_queue[i].data <= (size == 3'b110) ? single_float : data[31:0];
            end

            always_ff @( posedge clock ) begin : entry_size_update
                if (~reset_n)
                    store_queue[i].size <= 2'b0;
                else if (~buffer_full & store_double & (queue_write_ptr == i))
                    store_queue[i].size <= 2'b11;
                else if (~buffer_full & store_enable & (queue_write_ptr == i))
                    store_queue[i].size <= (size ==? 3'b11z) ? 2'b11 : size[1:0];
            end


            always_ff @( posedge clock ) begin : entry_age_update
                if (~reset_n)
                    store_queue[i].age <= 13'b0;
                else if (~buffer_full & (store_double | store_enable) & (queue_write_ptr == i))
                    store_queue[i].age <= 13'b0;
                else
                    store_queue[i].age <= store_queue[i].age + 1'b1;
            end

        end
    endgenerate


    always_comb begin : axi_wr_input_update
        axi_wr_addr = store_queue[queue_read_ptr].address;
        axi_wr_data = store_queue[queue_read_ptr].data;
        axi_wr_size = store_queue[queue_read_ptr].size;
    end

    
endmodule