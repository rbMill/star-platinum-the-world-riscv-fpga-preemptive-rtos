module trap_handler (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           global_enable,
    input   logic   [31:0]  mie_csr,
    input   logic   [31:0]  mip_csr,
    input   logic           invalid_instr,
    input   logic           misalign_jump,
    input   logic           misalign_load,
    input   logic           misalign_store,
    input   logic           invalid_csr_write,
    input   logic           mcall_trig,
    input   logic   [31:0]  ex_pc,
    input   logic   [31:0]  ex_pc_next,
    output  logic           trap_trig,
    output  logic   [31:0]  trap_number,
    output  logic   [31:0]  trap_pc
);


    always_comb begin : exception_trig_update
        trap_trig = invalid_instr | misalign_jump | misalign_load | misalign_store | invalid_csr_write | mcall_trig;
    end

    always_comb begin
        if (misalign_jump)
            trap_number = 32'h0;
        else if (invalid_instr)
            trap_number = 32'h2;
        else if (misalign_load)
            trap_number = 32'h5;
        else if (misalign_store)
            trap_number = 32'h6;
        else if (invalid_csr_write)
            trap_number = 32'h2;
        else if (mcall_trig)
            trap_number = 32'hB;
        else if (global_enable && (mie_csr & mip_csr)) begin

            trap_number[31] = 1'b1;
            foreach (mie_csr[i]) begin
                if (mie_csr[i] & mip_csr[i]) begin
                    trap_number[30:0] = i;
                    break;
                end
            end

        end
        else
            trap_number = 32'b0;
    end


    always_comb begin : trap_pc_set
        if (misalign_jump)
            trap_pc = ex_pc;
        else if (invalid_instr)
            trap_pc = ex_pc;
        else if (misalign_load)
            trap_pc = ex_pc;
        else if (misalign_store)
            trap_pc = ex_pc;
        else if (invalid_csr_write)
            trap_pc = ex_pc;
        else if (mcall_trig)
            trap_pc = ex_pc;
        else if (global_enable && (mie_csr & mip_csr))
            trap_pc = ex_pc_next;
        else
            trap_pc = 32'bX;
    end
    

endmodule