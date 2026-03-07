module csr_mtvec (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           mtvec_active,
    input   logic   [ 1:0]  mtvec_op,
    input   logic   [31:0]  mtvec_in,
    output  logic   [31:0]  mtvec,
    output  logic   [31:0]  mtvec_csr,
    output  logic           mode_vector
);


    always_ff @( posedge clock ) begin : mtvec_update
        if (~reset_n)
            mtvec <= 32'b0;
        else if (mm_stall)
            mtvec <= mtvec;
        else if (mtvec_active)
            case (mtvec_op)
                2'b01  : mtvec <=  mtvec_in & ~32'h2;
                2'b10  : mtvec <= (mtvec_in | mtvec) & ~32'h2;
                2'b11  : mtvec <= ~mtvec_in & mtvec;
                default: mtvec <=  mtvec;
            endcase
    end

    always_comb begin : pc_signals_set
        mtvec_csr   = {mtvec[31:2], 2'b0};
        mode_vector =  mtvec[0];
    end

    
endmodule