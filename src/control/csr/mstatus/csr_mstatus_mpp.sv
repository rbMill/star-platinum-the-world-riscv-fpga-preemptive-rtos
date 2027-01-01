module csr_mstatus_mpp (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           trap_trig,
    input   logic   [1:0]   machine_state,
    input   logic           mpp_active,
    input   logic   [1:0]   mpp_in,
    input   logic   [1:0]   mpp_op,
    output  logic   [1:0]   mpp,
    output  logic   [1:0]   mpp_csr
);


    logic   [1:0]   mpp_next;

    always_comb begin : mpp_next_set
        case (mpp_op)
            2'b01  : mpp_next =  mpp_in;
            2'b10  : mpp_next =  mpp_in | mpp;
            2'b11  : mpp_next = ~mpp_in & mpp;
            default: mpp_next =  mpp;
        endcase
    end


    always_ff @( posedge clock ) begin : mpp_update
        if (~reset_n)
            mpp <= 2'b11;
        else if (mm_stall)
            mpp <= mpp;
        else if (trap_trig)
            mpp <= machine_state;
        else if (mpp_active & ((mpp_next == 2'b11) | (mpp_next == 2'b00)))    // only M and U exist
            mpp <= mpp_next;
    end


    always_comb begin : mpp_csr_update
        mpp_csr = mpp;
    end

    
endmodule