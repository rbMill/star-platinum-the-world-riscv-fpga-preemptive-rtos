module csr_mip (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,

    input   logic           soft_intr,
    input   logic           timer_intr,

    input   logic           irq_uart,
    
    input   logic           mip_active,
    input   logic   [ 1:0]  mip_op,
    input   logic   [31:0]  mip_in,
    output  logic   [31:0]  mip,
    output  logic   [31:0]  mip_csr
);


    always_ff @( posedge clock ) begin : mip_update
        if (~reset_n)
            mip <= 32'b0;
        else if (mm_stall)
            mip <= mip;
        else if (mip_active)
            case (mip_op)
                2'b01  : mip <=  mip_in;
                2'b10  : mip <=  mip_in | mip;
                2'b11  : mip <= ~mip_in & mip; 
                default: mip <= mip;
            endcase
        else if (irq_uart | soft_intr | timer_intr) begin
            mip[ 3] <= soft_intr;
            mip[ 7] <= timer_intr;
            mip[16] <= irq_uart;
        end
    end


    always_comb begin : mip_csr_set
        mip_csr = mip;
    end

    
endmodule