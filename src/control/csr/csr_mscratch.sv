module csr_mscratch (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    
    input   logic           mscratch_active,
    input   logic   [ 1:0]  mscratch_op,
    input   logic   [31:0]  mscratch_in,
    output  logic   [31:0]  mscratch
);


    always_ff @( posedge clock ) begin : mscratch_update
        if (~reset_n)
            mscratch <= 32'b0;
        else if (mm_stall)
            mscratch <= mscratch;
        else if (mscratch_active)
            case (mscratch_op)
                2'b01  : mscratch <=  mscratch_in;
                2'b10  : mscratch <=  mscratch_in | mscratch;
                2'b11  : mscratch <= ~mscratch_in & mscratch; 
                default: mscratch <=  mscratch;
            endcase
    end

    
endmodule