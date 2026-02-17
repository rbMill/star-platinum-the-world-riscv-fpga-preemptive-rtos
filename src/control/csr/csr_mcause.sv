module csr_mcause (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           trap_trig,
    input   logic   [31:0]  trap_number,
    input   logic           mcause_active,
    input   logic   [ 1:0]  mcause_op,
    input   logic   [31:0]  mcause_in,
    output  logic   [31:0]  mcause
);


    always_ff @( posedge clock ) begin : mcause_update
        if (~reset_n)
            mcause <= 32'b0;
        else if (mm_stall)
            mcause <= mcause;
        else if (trap_trig)
            mcause <= trap_number;
        else if (mcause_active)
            case (mcause_op)
                2'b01  : mcause <=  mcause_in;
                2'b10  : mcause <=  mcause_in | mcause;
                2'b11  : mcause <= ~mcause_in & mcause;
                default: mcause <= mcause;
            endcase
    end

    
endmodule