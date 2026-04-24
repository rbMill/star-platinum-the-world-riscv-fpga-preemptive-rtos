module csr_decoder (
    input   logic   [ 1:0]  machine_state,
    input   logic   [11:0]  csr_addr,
    input   logic           csr_active,

    input   logic           invalid_csr_write,
    
    output  logic           fflags_active,
    output  logic           frm_active,
    output  logic           fcsr_active,

    output  logic           mstatus_active,
    output  logic           mie_active,
    output  logic           mtvec_active,
    output  logic           mstatush_active,
    output  logic           mscratch_active,
    output  logic           mepc_active,
    output  logic           mcause_active,
    output  logic           mtval_active,
    output  logic           mip_active,
    output  logic           mcountinhibit_active,
    output  logic           mcycle_active,
    output  logic           minstret_active,
    output  logic           mcycleh_active,
    output  logic           minstreth_active
);


    always_comb begin : csr_active_update
        // CSR
        fflags_active   = ~invalid_csr_write & csr_active & (csr_addr == 12'h001);
        frm_active      = ~invalid_csr_write & csr_active & (csr_addr == 12'h002);
        fcsr_active     = ~invalid_csr_write & csr_active & (csr_addr == 12'h003);

        // M-mode
        mstatus_active  = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'h300);
        mie_active      = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'h304);
        mtvec_active    = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'h305);
        mstatush_active = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'h310);

        mscratch_active = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'h340);
        mepc_active     = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'h341);
        mcause_active   = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'h342);
        mtval_active    = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'h343);
        mip_active      = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'h344);

        // Machine counters
        mcountinhibit_active = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'h320);
        mcycle_active        = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'hB00);
        minstret_active      = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'hB02);
        mcycleh_active       = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'hB80);
        minstreth_active     = ~invalid_csr_write & csr_active & (machine_state >= 2'b11) & (csr_addr == 12'hB82);
    end

    
endmodule