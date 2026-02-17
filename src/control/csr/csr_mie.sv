module csr_mie (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    
    input   logic           mie_active,
    input   logic   [ 1:0]  mie_op,
    input   logic   [31:0]  mie_in,
    output  logic   [31:0]  mie,
    output  logic   [31:0]  mie_csr
);


    always_ff @( posedge clock ) begin : mie_update
        if (~reset_n)
            mie <= 32'b0;
        else if (mm_stall)
            mie <= mie;
        else if (mie_active)
            case (mie_op)
                2'b01  : mie <=  mie_in;
                2'b10  : mie <=  mie_in | mie;
                2'b11  : mie <= ~mie_in & mie; 
                default: mie <= mie;
            endcase
    end


    always_comb begin : mie_csr_set
        mie_csr = mie;
    end

    
endmodule