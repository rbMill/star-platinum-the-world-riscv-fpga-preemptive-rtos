import axi_slave_pkg::*;

module axi_excl_manager #(
    parameter AXI_ID_WIDTH = 9,
    parameter AXI_ADDR_WIDTH = 32
) (
    input   logic                           axi_clock,
    input   logic                           axi_reset_n,

    input   axi_slave_state_t               state,
    input   axi_slave_state_t               next_state,

    input   logic   [  AXI_ID_WIDTH-1:0]    axi_arid,
    input   logic   [AXI_ADDR_WIDTH-1:0]    axi_araddr,
    input   logic                  [7:0]    axi_arlen,
    input   logic                           axi_arlock,
    input   logic   [  AXI_ID_WIDTH-1:0]    axi_awid,
    input   logic   [AXI_ADDR_WIDTH-1:0]    axi_awaddr,
    input   logic                  [7:0]    axi_awlen,
    input   logic                           axi_awlock,

    output  logic                           excl_success,
    output  logic                           excl_fail
);

    logic   id_mismatch;
    logic   addr_mismatch;


    typedef struct packed {
        logic                           active;
        logic   [  AXI_ID_WIDTH-1:0]    id;
        logic   [AXI_ADDR_WIDTH-1:0]    start_address;
        logic   [AXI_ADDR_WIDTH-1:0]    end_address;
    } exclusive_transaction_t;

    exclusive_transaction_t transactions;


    always_comb begin : addr_match_set
        logic [AXI_ADDR_WIDTH-1:0] addr_start;
        logic [AXI_ADDR_WIDTH-1:0] addr_end;

        addr_start = axi_awaddr;
        addr_end = axi_awaddr + {axi_awlen, 2'b0};

        id_mismatch = (transactions.id == axi_awid);

        addr_mismatch = ((addr_start < transactions.start_address) & (addr_end < transactions.start_address)) | ((addr_start > transactions.end_address) & (addr_end > transactions.end_address));
    end


    always_ff @( posedge axi_clock ) begin : active_update
        if (~axi_reset_n)
            transactions.active <= 1'b0;
        else if (~transactions.active & (state == IDLE) & (next_state == READ_ADDR))
            transactions.active <= axi_arlock;
        else if (transactions.active & (state == IDLE) & (next_state == WRITE_ADDR))
            transactions.active <= addr_mismatch;
    end


    always_ff @( posedge axi_clock ) begin : id_update
        if (~axi_reset_n)
            transactions.id <= (AXI_ID_WIDTH)'(0);
        else if (~transactions.active & (state == IDLE) & (next_state == READ_ADDR))
            transactions.id <= axi_arid;
    end


    always_ff @( posedge axi_clock ) begin : start_address_update
        if (~axi_reset_n)
            transactions.start_address <= (AXI_ADDR_WIDTH)'(0);
        else if (~transactions.active & (state == IDLE) & (next_state == READ_ADDR))
            transactions.start_address <= axi_araddr;
    end


    always_ff @( posedge axi_clock ) begin : end_address_update
        if (~axi_reset_n)
            transactions.end_address <= (AXI_ADDR_WIDTH)'(0);
        else if (~transactions.active & (state == IDLE) & (next_state == READ_ADDR));
            transactions.end_address <= axi_araddr + {axi_arlen, 2'b0};
    end


    always_ff @( posedge axi_clock ) begin : excl_success_update
        if (~axi_reset_n)
            excl_success <= 1'b0;
        else if ((state == IDLE) & (next_state == READ_ADDR))
            excl_success <= ~transactions.active & axi_arlock;
        else if ((state == IDLE) & (next_state == WRITE_ADDR))
            excl_success <=  transactions.active & axi_awlock & ~addr_mismatch & ~id_mismatch;
    end


    always_ff @( posedge axi_clock ) begin : excl_fail_update
        if (~axi_reset_n)
            excl_fail <= 1'b0;
        else if ((state == IDLE) & (next_state == READ_ADDR))
            excl_fail <= transactions.active & axi_arlock;
        else if ((state == IDLE) & (next_state == WRITE_ADDR))
            excl_fail <= axi_awlock & ~(addr_mismatch & id_mismatch & transactions.active);
    end


endmodule