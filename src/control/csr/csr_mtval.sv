module csr_mtval (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           trap_trig,
    input   logic   [31:0]  trap_value,
    input   logic           mtval_active,
    input   logic   [31:0]  mtval_in,
    input   logic   [ 1:0]  mtval_op,
    output  logic   [31:0]  mtval
);


    always_ff @( posedge clock ) begin : mtval_update
        if (~reset_n)
            mtval <= 32'b0;
        else if (mm_stall)
            mtval <= mtval;
        else if (trap_trig)
            mtval <= trap_value;
        else if (mtval_active)
            case (mtval_op)
                2'b01  : mtval <=  mtval_in;
                2'b10  : mtval <=  mtval_in | mtval;
                2'b11  : mtval <= ~mtval_in & mtval;
                default: mtval <=  mtval;
            endcase
    end

    
endmodule