module csr_mcountinhibit (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,

    input   logic           mcountinhibit_active,
    input   logic   [ 1:0]  mcountinhibit_op,
    input   logic   [31:0]  mcountinhibit_in,
    output  logic   [31:0]  mcountinhibit
);

    always_comb begin : fixed_bits
        mcountinhibit[1] = 1'b0;
        mcountinhibit[31:3] = 1'b0;
    end


    always_ff @( posedge clock ) begin : mcountinhibit_cycle_update
        if (~reset_n)
            mcountinhibit[0] <= 1'b0;
        else if (mm_stall)
            mcountinhibit[0] <= mcountinhibit[0];
        else if (mcountinhibit_active)
            case (mcountinhibit_op)
                2'b01  : mcountinhibit[0] <=  mcountinhibit_in[0];
                2'b10  : mcountinhibit[0] <=  mcountinhibit_in[0] | mcountinhibit[0]; 
                2'b11  : mcountinhibit[0] <= ~mcountinhibit_in[0] & mcountinhibit[0]; 
                default: mcountinhibit[0] <=  mcountinhibit[0];
            endcase
    end


    always_ff @( posedge clock ) begin : mcountinhibit_instret_update
        if (~reset_n)
            mcountinhibit[2] <= 1'b0;
        else if (mm_stall)
            mcountinhibit[2] <= mcountinhibit[2];
        else if (mcountinhibit_active)
            case (mcountinhibit_op)
                2'b01  : mcountinhibit[2] <=  mcountinhibit_in[2];
                2'b10  : mcountinhibit[2] <=  mcountinhibit_in[2] | mcountinhibit[2]; 
                2'b11  : mcountinhibit[2] <= ~mcountinhibit_in[2] & mcountinhibit[2]; 
                default: mcountinhibit[2] <=  mcountinhibit[2];
            endcase
    end

endmodule