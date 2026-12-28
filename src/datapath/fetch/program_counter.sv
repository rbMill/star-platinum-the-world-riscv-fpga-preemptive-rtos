module program_counter (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           if_stall,
    input   logic           ex_fencei,
    input   logic   [31:0]  ex_pc_next,
    input   logic   [31:0]  pc_addr,
    output  logic   [31:0]  if_pc,

    input   logic           trap_trig,
    input   logic   [31:0]  trap_number,
    input   logic           mode_vector,
    input   logic   [31:0]  mtvec_csr,

    input   logic           mret_trig,
    input   logic   [31:0]  mepc_csr
);


    always_ff @( posedge clock ) begin : pc_update
        if (~reset_n)
            if_pc <= 32'b0;
        else if (if_stall)
            if_pc <= if_pc;
        else if (trap_trig)
            if (trap_number[31] & mode_vector)
                if_pc <= mtvec_csr + {trap_number[29:0], 2'b0};
            else
                if_pc <= mtvec_csr;
        else if (mret_trig)
            if_pc <= mepc_csr;
        else if (ex_fencei)
            if_pc <= ex_pc_next;
        else
            if_pc <= pc_addr;
    end


endmodule