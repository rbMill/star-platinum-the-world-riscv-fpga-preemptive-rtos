module csr_mstatus_mie (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,

    input   logic           trap_trig,
    input   logic           mret_trig,
    input   logic           mpie,
    
    input   logic           mie_active,
    input   logic   [ 1:0]  mie_op,
    input   logic           mie_in,
    output  logic           mie
);


    always_ff @( posedge clock ) begin : mie_update
        if (~reset_n)
            mie <= 1'b0;
        else if (mm_stall)
            mie <= mie;
        else if (trap_trig)
            mie <= 1'b0;
        else if (mret_trig)
            mie <= mpie;
        else if (mie_active)
            case (mie_op)
                2'b01  : mie <=  mie_in;
                2'b10  : mie <=  mie_in | mie;
                2'b11  : mie <= ~mie_in & mie;
                default: mie <=  mie;
            endcase
    end

    
endmodule