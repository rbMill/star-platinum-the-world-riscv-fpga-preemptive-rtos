module axi_sdram_bridge #(
    parameter AXI_ADDR_WIDTH = 32,
    parameter AXI_DATA_WIDTH = 32,

    parameter MAX_BURST_LENGTH = 8
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,

    input   logic                           read_enable,
    input   logic   [AXI_ADDR_WIDTH-1:0]    start_address,
    input   logic                           read_valid_sdram,
    input   logic   [AXI_DATA_WIDTH-1:0]    read_data [0:MAX_BURST_LENGTH-1],
    input   logic                           atomic,
    input   logic                  [3:0]    atomic_op,
    input   logic   [AXI_DATA_WIDTH-1:0]    atomic_data,
    input   logic                           write_enable,
    input   logic   [AXI_DATA_WIDTH-1:0]    write_data,
    input   logic   [AXI_DATA_WIDTH/8-1:0]  write_mask,
    input   logic                           write_ready_sdram,

    output  logic                           read_valid,
    output  logic                           read_enable_sdram,
    output  logic                           write_enable_sdram,
    output  logic                           write_ready,
    output  logic   [AXI_ADDR_WIDTH-1:0]    address_sdram,
    output  logic   [AXI_DATA_WIDTH-1:0]    write_data_sdram,
    output  logic   [AXI_DATA_WIDTH/8-1:0]  write_mask_sdram
);

    logic read_enable_inhibit;
    logic read_valid_inhibit;
    // logic write_enable_inhibit;
    logic write_ready_inhibit;
    logic [AXI_ADDR_WIDTH-1:5] read_prefix;
    logic atomic_write_done;

    logic read_active;

    logic [AXI_DATA_WIDTH-1:0] atomic_memdata;
    logic [AXI_DATA_WIDTH-1:0] atomic_result;


    always_comb begin : atomic_result_set
        atomic_memdata = read_data[start_address[4:2]];

        case (atomic_op)
            4'h1 : atomic_result = atomic_data ^ atomic_memdata;
            4'h2 : atomic_result = atomic_data | atomic_memdata;
            4'h3 : atomic_result = atomic_data & atomic_memdata;
            4'h4 : atomic_result = ({atomic_memdata[AXI_DATA_WIDTH-1], atomic_data[AXI_DATA_WIDTH-2:0]} < {atomic_data[AXI_DATA_WIDTH-1], atomic_memdata[AXI_DATA_WIDTH-2:0]}) ? atomic_data : atomic_memdata; 
            4'h5 : atomic_result = ({atomic_memdata[AXI_DATA_WIDTH-1], atomic_data[AXI_DATA_WIDTH-2:0]} < {atomic_data[AXI_DATA_WIDTH-1], atomic_memdata[AXI_DATA_WIDTH-2:0]}) ? atomic_memdata : atomic_data; 
            4'h6 : atomic_result = (atomic_data < atomic_memdata) ? atomic_data : atomic_memdata; 
            4'h7 : atomic_result = (atomic_data < atomic_memdata) ? atomic_memdata : atomic_data; 
            4'h8 : atomic_result = atomic_data + atomic_memdata;
            4'h9 : atomic_result = atomic_data;
            default: atomic_result = '0;
        endcase
    end

    always_ff @( posedge axi_clock ) begin : read_active_update
        if (~axi_reset_n)
            read_active <= 1'b0;
        else if (~read_enable)
            read_active <= 1'b0;
        else
            read_active <= read_active ? (read_prefix == start_address[AXI_ADDR_WIDTH-1:5]) : read_valid_sdram;
    end

    always_ff @( posedge axi_clock ) begin : read_addr_update
        if (~axi_reset_n)
            read_prefix <= (AXI_ADDR_WIDTH-5)'(0);
        else if (read_valid_sdram)
            read_prefix <= start_address[AXI_ADDR_WIDTH-1:5];
    end

    always_ff @( posedge axi_clock ) begin : atomic_write_done_update
        if (~axi_reset_n)
            atomic_write_done <= 1'b0;
        else if (~read_enable)
            atomic_write_done <= 1'b0;
        else if (write_ready_sdram)
            atomic_write_done <= 1'b1;
    end


    always_comb begin : inhibit_set
        read_enable_inhibit = read_active & (read_prefix == start_address[AXI_ADDR_WIDTH-1:5]);
        read_valid_inhibit = (atomic & ~atomic_write_done) | ~(read_prefix == start_address[AXI_ADDR_WIDTH-1:5]);
        // write_enable_inhibit = atomic & read_enable & ~(read_active ^ atomic_write_done);
        write_ready_inhibit = atomic & read_enable;

        read_enable_sdram = read_enable & ~read_enable_inhibit;
        read_valid = read_active & ~read_valid_inhibit;
        write_enable_sdram = write_enable | (atomic & read_enable & read_active & ~atomic_write_done);
        write_ready = write_ready_sdram & ~write_ready_inhibit;

        if (atomic & read_active)
            address_sdram = start_address;
        else if (read_enable)
            address_sdram = {start_address[AXI_ADDR_WIDTH-1:5], 5'b0};
        else
            address_sdram = start_address;

        if (atomic & read_active) begin
            write_data_sdram = atomic_result;
            write_mask_sdram = '1;
        end
        else begin
            write_data_sdram = write_data;
            write_mask_sdram = write_mask;
        end

    end
    
endmodule