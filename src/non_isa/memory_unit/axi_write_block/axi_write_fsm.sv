
module axi_write_fsm import  axi_write_pkg::*; #(
    parameter logic [7:0] AXI_ID = 8'b0
) (
    axi_if.m_write  bus,

    input   logic   [ 1:0]      axi_wr_size,
    input   axi_write_state_t   next_state,
    input   logic   [31:0]      next_axi_awaddr,
    input   logic               next_axi_awvalid,
    input   logic   [31:0]      next_axi_wdata,
    input   logic   [ 3:0]      next_axi_wstrb,
    input   logic               next_axi_wvalid,
    input   logic               next_axi_bready,
    input   logic               next_axi_wr_done,
    output  axi_write_state_t   state,
    output  logic               axi_wr_done

);



    always_ff @( posedge bus.m_axi_clock ) begin : state_update
        if (~bus.m_axi_reset_n)
            state <= IDLE;
        else
            state <= next_state;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : awid_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_awid <= AXI_ID;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : awaddr_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_awaddr <= 32'b0;
        else
            bus.m_axi_awaddr <= next_axi_awaddr;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : awlen_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_awlen <= 8'b0;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : awsize_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_awsize <= 3'b0;
        else
            bus.m_axi_awsize <= {1'b0, axi_wr_size};
    end


    always_ff @( posedge bus.m_axi_clock ) begin : awburst_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_awburst <= 2'b0;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : awlock_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_awlock <= 1'b0;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : awprot_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_awprot <= 3'b0;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : awuser_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_awuser <= 8'b0;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : awvalid_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_awvalid <= 1'b0;
        else
            bus.m_axi_awvalid <= next_axi_awvalid;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : wdata_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_wdata <= 32'b0;
        else
            bus.m_axi_wdata <= next_axi_wdata;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : wstrb_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_wstrb <= 4'b0;
        else
            bus.m_axi_wstrb <= next_axi_wstrb;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : wlast_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_wlast <= 1'b1;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : wuser_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_wuser <= 8'b0;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : wvalid_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_wvalid <= 1'b0;
        else
            bus.m_axi_wvalid <= next_axi_wvalid;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : bready_update
        if (~bus.m_axi_reset_n)
            bus.m_axi_bready <= 1'b0;
        else
            bus.m_axi_bready <= next_axi_bready;
    end


    always_ff @( posedge bus.m_axi_clock ) begin : axi_wr_done_update
        if (~bus.m_axi_reset_n)
            axi_wr_done <= 1'b0;
        else
            axi_wr_done <= next_axi_wr_done;
    end
    
    
endmodule