
module axi_read_fsm import axi_read_pkg::*; #(
    parameter logic [7:0]   AXI_ID = 8'b0
) (
    axi_if.m_read   bus,

    input   logic   [31:0]      axi_rd_addr,
    input   logic   [ 2:0]      axi_rd_length,
    input   axi_read_state_t    next_state,
    input   logic   [ 2:0]      next_count,
    input   logic               next_rd_done,
    input   logic   [ 7:0]      next_arlen,
    input   logic   [ 2:0]      next_arsize,
    input   logic               next_arvalid,
    input   logic   [ 2:0]      buffer_addr,
    input   logic               buffer_write,
    input   logic   [31:0]      next_addr_val,
    output  axi_read_state_t    state,
    output  logic   [ 2:0]      count,
    output  logic   [ 2:0]      max_count,
    output  logic               axi_rd_done,
    output  logic   [31:0]      axi_addr_val,
    output  logic   [31:0]      axi_rd_out  [0:7]
);


    always_ff @( posedge bus.m_axi_clock ) begin : state_update
        if (~bus.m_axi_reset_n)
            state <= IDLE;
        else
            state <= next_state;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : count_update
        if (~bus.m_axi_reset_n)
            count <= 3'b0;
        else
            count <= next_count;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : max_count_update
        if (~bus.m_axi_reset_n)
            max_count <= 3'b0;
        else if (state == READ_ADDR)
            max_count <= axi_rd_length;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : axi_arid_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_arid <= AXI_ID;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : axi_araddr_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_araddr <= 32'b0;
        else
            bus.m_axi_araddr <= axi_rd_addr;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : axi_arlen_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_arlen <= 8'b0;
        else
            bus.m_axi_arlen <= next_arlen;
    end


    always_ff @( posedge bus.m_axi_clock  ) begin : axi_arsize_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_arsize <= 3'b0;
        else
            bus.m_axi_arsize <= next_arsize;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : axi_arburst_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_arburst <= 2'b01;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : axi_arlock_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_arlock <= 1'b0;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : axi_arprot_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_arprot <= 3'b0;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : axi_arvalid_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_arvalid <= 1'b0;
        else
            bus.m_axi_arvalid <= next_arvalid;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : axi_rready_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_rready <= 1'b1;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : axi_rd_done_update
        if (~bus.m_axi_reset_n)
            axi_rd_done <= 1'b0;
        else
            axi_rd_done <= next_rd_done;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : axi_addr_val_update
        if (~bus.m_axi_reset_n)
            axi_addr_val <= 32'b0;
        else
            axi_addr_val <= next_addr_val;
    end


    generate
        for (genvar i = 0; i < 8; i++) begin

            always_ff @( posedge bus.m_axi_clock ) begin : axi_rd_out_update
                if (~bus.m_axi_reset_n)
                    axi_rd_out[i] <= 32'b0;
                else if (buffer_write & (buffer_addr == i))
                    axi_rd_out[i] <= bus.m_axi_rdata;
            end

        end
    endgenerate

    
endmodule