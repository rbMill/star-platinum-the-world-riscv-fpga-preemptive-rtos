module store_buffer #(
    parameter AXI_ID_WIDTH = 8,
    parameter AXI_ADDR_WIDTH = 32,
    parameter AXI_DATA_WIDTH = 32,

    parameter AXI_ID = 0
) (
    axi_if  bus,

    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           atomic,
    input   logic           store_enable,
    input   logic   [31:0]  address,
    input   logic   [63:0]  data,
    input   logic   [ 2:0]  size,
    output  logic           atomic_fail,
    output  logic           store_ready
);

    localparam MAX_BURST_LENGTH = 2;
    localparam MASK_WIDTH = AXI_DATA_WIDTH/8;

    logic [7:0] length;
    logic [2:0] wsize;
    logic [MASK_WIDTH-1:0] wmask;

    logic [31:0] next_data [0:MAX_BURST_LENGTH-1];


    axi_write_top #(
        .AXI_ID_WIDTH   (AXI_ID_WIDTH),
        .AXI_ADDR_WIDTH (AXI_ADDR_WIDTH),
        .AXI_DATA_WIDTH (AXI_DATA_WIDTH),
        .MAX_BURST_LENGTH(MAX_BURST_LENGTH),
        .AXI_ID         (AXI_ID)
    ) memory_if (
        .start_address  (address),
        .length         (length),
        .size           (wsize),
        .atomic         (atomic),
        .atomic_fail    (atomic_fail),
        .store_enable   (store_enable),
        .store_data     (next_data),
        .store_mask     (wmask),
        .store_done     (store_ready),
        .store_ack      (~mm_stall),
        .axi_clock      (bus.axi_clock),
        .axi_reset_n    (bus.axi_reset_n),
        .axi_awid       (bus.axi_awid),
        .axi_awaddr     (bus.axi_awaddr),
        .axi_awlen      (bus.axi_awlen),
        .axi_awsize     (bus.axi_awsize),
        .axi_awburst    (bus.axi_awburst),
        .axi_awlock     (bus.axi_awlock),
        .axi_awprot     (bus.axi_awprot),
        .axi_awvalid    (bus.axi_awvalid),
        .axi_awready    (bus.axi_awready),
        .axi_wdata      (bus.axi_wdata),
        .axi_wstrb      (bus.axi_wstrb),
        .axi_wlast      (bus.axi_wlast),
        .axi_wvalid     (bus.axi_wvalid),
        .axi_wready     (bus.axi_wready),
        .axi_bid        (bus.axi_bid),
        .axi_bresp      (bus.axi_bresp),
        .axi_bvalid     (bus.axi_bvalid),
        .axi_bready     (bus.axi_bready)
    );


    always_comb begin
        casez (size)
            3'b000  : case (address[1:0])
                2'b00   : next_data = '{{24'b0, data[7:0]}, 32'b0}; 
                2'b01   : next_data = '{{16'b0, data[7:0],  8'b0}, 32'b0}; 
                2'b10   : next_data = '{{ 8'b0, data[7:0], 16'b0}, 32'b0}; 
                2'b11   : next_data = '{{data[7:0], 24'b0}, 32'b0}; 
                default : next_data = '{32'bX, 32'bX};
            endcase

            3'b001  : case (address[1:0])
                2'b00   : next_data = '{{16'b0, data[15:0]}, 32'b0};
                2'b10   : next_data = '{{data[15:0], 16'b0}, 32'b0}; 
                default : next_data = '{32'bX, 32'bX};
            endcase

            3'bz10  : case (address[1:0])
                2'b00   : next_data = '{data[31:0], 32'b0};
                default : next_data = '{32'bX, 32'bX};
            endcase

            3'b111  : next_data = '{data[31:0], data[63:32]};

            default : next_data = '{32'bX, 32'bX};
        endcase

    end


    always_comb begin : length_set
        length = {7'b0, &size};
    end


    always_comb begin : wsize_set
        if (&size[1:0])
            wsize = 3'b10;
        else
            wsize = {1'b0, size[1:0]};
    end


    always_comb begin : wmask_set
        casez (size)
            3'b000  : begin
                case (address[1:0])
                    2'b00   : wmask = 4'b0001;
                    2'b01   : wmask = 4'b0010;
                    2'b10   : wmask = 4'b0100;
                    2'b11   : wmask = 4'b1000;
                    default : wmask = 4'bX;
                endcase
            end

            3'b001  : begin
                case (address[1:0])
                    2'b00   : wmask = 4'b0011; 
                    2'b10   : wmask = 4'b1100; 
                    default : wmask = 4'bX; 
                endcase
            end

            3'bz10  : wmask = 4'b1111;
            3'b111  : wmask = 4'b1111;
            default : wmask = 4'bX;
        endcase
    end
    

    
endmodule