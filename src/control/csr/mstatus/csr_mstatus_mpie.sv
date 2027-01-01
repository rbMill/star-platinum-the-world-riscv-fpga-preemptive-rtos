module csr_mstatus_mpie (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,

    input   logic           trap_trig,
    input   logic           mret_trig,
    input   logic           mie,

    input   logic           mpie_active,
    input   logic   [ 1:0]  mpie_op,
    input   logic           mpie_in,
    output  logic           mpie
);


    always_ff @( posedge clock ) begin : mpie_update
        if (~reset_n)
            mpie <= 1'b0;
        else if (mm_stall)
            mpie <= mpie;
        else if (trap_trig)
            mpie <= mie;
        else if (mret_trig)
            mpie <= 1'b1;
        else if (mpie_active)
            case (mpie_op)
                2'b01  : mpie <=  mpie_in;
                2'b10  : mpie <=  mpie_in | mpie;
                2'b11  : mpie <= ~mpie_in & mpie; 
                default: mpie <=  mpie;
            endcase
    end

    
endmodule