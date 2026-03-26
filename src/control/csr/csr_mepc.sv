module csr_mepc (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,

    input   logic           trap_trig,
    input   logic   [31:0]  trap_pc,

    input   logic           mepc_active,
    input   logic   [ 1:0]  mepc_op,
    input   logic   [31:0]  mepc_in,
    output  logic   [31:0]  mepc,
    output  logic   [31:0]  mepc_csr
);


    always_ff @( posedge clock ) begin : mepc_update
        if (~reset_n)
            mepc <= 32'b0;
        else if (mm_stall)
            mepc <= mepc;
        else if (trap_trig)
            mepc <= trap_pc;
        else if (mepc_active)
            case (mepc_op)
                2'b01  : mepc <=  mepc_in;
                2'b10  : mepc <=  mepc_in | mepc;
                2'b11  : mepc <= ~mepc_in & mepc; 
                default: mepc <= mepc;
            endcase
    end


    always_comb begin : mepc_csr_update
        mepc_csr = mepc;
    end

    
endmodule