module axi_slave_rdata_ch #(
    parameter AXI_ID_WIDTH = 9,
    parameter AXI_DATA_WIDTH = 32
) (
    input   logic                   axi_clock,
    input   logic                   axi_reset_n,


    input   logic   [  AXI_ID_WIDTH-1:0]    axi_arid,
    output  logic   [  AXI_ID_WIDTH-1:0]    axi_rid,
    output  logic   [AXI_DATA_WIDTH-1:0]    axi_rdata,
    output  logic                  [1:0]    axi_rresp,
    output  logic                           axi_rlast,
    output  logic                           axi_rvalid,
    input   logic                           axi_rready,


);
    
endmodule