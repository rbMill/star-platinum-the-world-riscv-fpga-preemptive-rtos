import excpt_typedefs::*;
module trap_handler (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           ex_stall,
    input   logic           global_enable,
    input   logic   [31:0]  mie_csr,
    input   logic   [31:0]  mip_csr,
    input   logic           invalid_instr,
    // input   logic           misalign_jump,
    // input   logic           misalign_load,
    // input   logic           misalign_store,
    input   excpt_type_t    pma_excpt_type,
    input   logic           pma_exception,
    input   logic           invalid_csr_write,
    input   logic           ecall_trig,
    input   logic           ebreak_trig,
    input   logic   [31:0]  ex_pc,
    input   logic   [31:0]  ex_instr,
    input   logic   [31:0]  ex_pc_target,
    input   logic   [31:0]  ex_pc_next,
    input   logic           ex_pc_src,
    input   logic   [31:0]  ex_alu_result,
    output  logic           trap_pending,
    output  logic           trap_confirm,
    output  logic           trap_trig,
    output  logic   [31:0]  trap_number,
    output  logic   [31:0]  trap_pc,
    output  logic   [31:0]  trap_value
);

    logic [31:0] intr_triggered;
    logic [ 4:0] intr_number;

    always_comb begin : exception_trig_update
        intr_triggered = mie_csr & mip_csr;
        trap_pending = invalid_instr | pma_exception | invalid_csr_write | ecall_trig | ebreak_trig | (global_enable & |intr_triggered);
        trap_trig = trap_pending & trap_confirm;
    end

    always_comb begin : intr_selection
        logic [15:0] intr_bit_0;
        logic [ 7:0] intr_bit_1;
        logic [ 3:0] intr_bit_2;
        logic [ 1:0] intr_bit_3;
        logic        intr_bit_4;

        logic [ 1:0] temp_intr_1 [0:7];
        logic [ 2:0] temp_intr_2 [0:3];
        logic [ 3:0] temp_intr_3 [0:1];


        for (int i = 0; i < 16; i++) begin
            intr_bit_0[i] = ~intr_triggered[2*i] & intr_triggered[2*i+1]; 
        end

        for (int i = 0; i < 8; i++) begin
            intr_bit_1[i] = ~intr_bit_0[2*i] & intr_bit_0[2*i+1]; 
        end

        for (int i = 0; i < 8; i++) begin
            temp_intr_1[i] = {intr_bit_1[i], intr_bit_1[i] ? intr_bit_0[2*i+1] : intr_bit_0[2*i]};
        end

        for (int i = 0; i < 4; i++) begin
            intr_bit_2[i] = ~intr_bit_1[2*i] & intr_bit_1[2*i+1]; 
        end

        for (int i = 0; i < 4; i++) begin
            temp_intr_2[i] = {intr_bit_2[i], intr_bit_2[i] ? temp_intr_1[2*i+1] : temp_intr_1[2*i]};
        end

        for (int i = 0; i < 2; i++) begin
            intr_bit_3[i] = ~intr_bit_2[2*i] & intr_bit_2[2*i+1];
        end

        for (int i = 0; i < 2; i++) begin
            temp_intr_3[i] = {intr_bit_3[i], intr_bit_3[i] ? temp_intr_2[2*i+1] : temp_intr_2[2*i]};
        end

        intr_bit_4 = ~intr_bit_3[0] & intr_bit_3[1];

        intr_number = {intr_bit_4, intr_bit_4 ? temp_intr_3[1] : temp_intr_3[0]};
    end

    always_ff @( posedge clock ) begin : trap_number_update
        if (~reset_n)
            trap_number <= 32'b0;
        else if (pma_excpt_type.instr_accfault)
            trap_number <= 32'h1;
        else if (pma_excpt_type.misalign_jump)
            trap_number <= 32'h0;
        else if (invalid_instr)
            trap_number <= 32'h2;
        else if (pma_excpt_type.misalign_load)
            trap_number <= 32'h4;
        else if (pma_excpt_type.misalign_store)
            trap_number <= 32'h6;
        else if (invalid_csr_write)
            trap_number <= 32'h2;
        else if (ecall_trig)
            trap_number <= 32'hB;
        else if (ebreak_trig)
            trap_number <= 32'h3;
        else if (pma_excpt_type.load_accfault)
            trap_number <= 32'h5;
        else if (pma_excpt_type.store_accfault)
            trap_number <= 32'h7;
        else if (global_enable & (|intr_triggered)) begin
            trap_number <= {1'b1, 26'b0, intr_number};
            // priority case (1'b1)
            //     intr_triggered[ 0]: trap_number <= {1'b1, 26'b0, 5'h00};
            //     intr_triggered[ 1]: trap_number <= {1'b1, 26'b0, 5'h01};
            //     intr_triggered[ 2]: trap_number <= {1'b1, 26'b0, 5'h02};
            //     intr_triggered[ 3]: trap_number <= {1'b1, 26'b0, 5'h03};
            //     intr_triggered[ 4]: trap_number <= {1'b1, 26'b0, 5'h04};
            //     intr_triggered[ 5]: trap_number <= {1'b1, 26'b0, 5'h05};
            //     intr_triggered[ 6]: trap_number <= {1'b1, 26'b0, 5'h06};
            //     intr_triggered[ 7]: trap_number <= {1'b1, 26'b0, 5'h07};
            //     intr_triggered[ 8]: trap_number <= {1'b1, 26'b0, 5'h08};
            //     intr_triggered[ 9]: trap_number <= {1'b1, 26'b0, 5'h09};
            //     intr_triggered[10]: trap_number <= {1'b1, 26'b0, 5'h0A};
            //     intr_triggered[11]: trap_number <= {1'b1, 26'b0, 5'h0B};
            //     intr_triggered[12]: trap_number <= {1'b1, 26'b0, 5'h0C};
            //     intr_triggered[13]: trap_number <= {1'b1, 26'b0, 5'h0D};
            //     intr_triggered[14]: trap_number <= {1'b1, 26'b0, 5'h0E};
            //     intr_triggered[15]: trap_number <= {1'b1, 26'b0, 5'h0F};
            //     intr_triggered[16]: trap_number <= {1'b1, 26'b0, 5'h10};
            //     intr_triggered[17]: trap_number <= {1'b1, 26'b0, 5'h11};
            //     intr_triggered[18]: trap_number <= {1'b1, 26'b0, 5'h12};
            //     intr_triggered[19]: trap_number <= {1'b1, 26'b0, 5'h13};
            //     intr_triggered[20]: trap_number <= {1'b1, 26'b0, 5'h14};
            //     intr_triggered[21]: trap_number <= {1'b1, 26'b0, 5'h15};
            //     intr_triggered[22]: trap_number <= {1'b1, 26'b0, 5'h16};
            //     intr_triggered[23]: trap_number <= {1'b1, 26'b0, 5'h17};
            //     intr_triggered[24]: trap_number <= {1'b1, 26'b0, 5'h18};
            //     intr_triggered[25]: trap_number <= {1'b1, 26'b0, 5'h19};
            //     intr_triggered[26]: trap_number <= {1'b1, 26'b0, 5'h1A};
            //     intr_triggered[27]: trap_number <= {1'b1, 26'b0, 5'h1B};
            //     intr_triggered[28]: trap_number <= {1'b1, 26'b0, 5'h1C};
            //     intr_triggered[29]: trap_number <= {1'b1, 26'b0, 5'h1D};
            //     intr_triggered[30]: trap_number <= {1'b1, 26'b0, 5'h1E};
            //     intr_triggered[31]: trap_number <= {1'b1, 26'b0, 5'h1F};
            //     default: trap_number <= 32'bX;
            // endcase
        end
        else
            trap_number <= 32'b0;
    end


    always_ff @( posedge clock ) begin : trap_pc_update
        if (~reset_n)
            trap_pc <= 32'b0;
        else if (pma_excpt_type.instr_accfault)
            trap_pc <= ex_pc_src ? ex_pc_target : ex_pc_next;
        else if (pma_excpt_type.misalign_jump)
            trap_pc <= ex_pc;
        else if (invalid_instr)
            trap_pc <= ex_pc;
        else if (pma_excpt_type.misalign_load)
            trap_pc <= ex_pc;
        else if (pma_excpt_type.misalign_store)
            trap_pc <= ex_pc;
        else if (invalid_csr_write)
            trap_pc <= ex_pc;
        else if (ecall_trig)
            trap_pc <= ex_pc;
        else if (ebreak_trig)
            trap_pc <= ex_pc;
        else if (pma_excpt_type.load_accfault)
            trap_pc <= ex_pc;
        else if (pma_excpt_type.store_accfault)
            trap_pc <= ex_pc;
        else if (global_enable & (|intr_triggered))
            trap_pc <= ex_pc_next;
        else
            trap_pc <= 32'bX;
    end


    always_ff @( posedge clock ) begin : trap_value_update
        if (~reset_n)
            trap_value <= 32'b0;
        else if (pma_excpt_type.instr_accfault)
            trap_value <= ex_pc_src ? ex_pc_target : ex_pc_next;
        else if (pma_excpt_type.misalign_jump)
            trap_value <= ex_pc_target;
        else if (invalid_instr)
            trap_value <= ex_instr;
        else if (pma_excpt_type.misalign_load)
            trap_value <= ex_alu_result;
        else if (pma_excpt_type.misalign_store)
            trap_value <= ex_alu_result;
        else if (ebreak_trig)
            trap_value <= ex_pc;
        else if (pma_excpt_type.load_accfault)
            trap_value <= ex_alu_result;
        else if (pma_excpt_type.store_accfault)
            trap_value <= ex_alu_result;
        else
            trap_value <= 32'b0;
    end


    always_ff @( posedge clock ) begin : trap_trig_update
        if (~reset_n)
            trap_confirm <= 1'b0;
        else if (~ex_stall)
            trap_confirm <= 1'b0;
        else if (trap_pending)
            trap_confirm <= 1'b1;
    end
    

    // always_comb begin : exception_trig_update
    //     trap_trig = invalid_instr | misalign_jump | misalign_load | misalign_store | invalid_csr_write | ecall_trig | ebreak_trig;
    // end

    // always_comb begin
    //     if (misalign_jump)
    //         trap_number = 32'h0;
    //     else if (invalid_instr)
    //         trap_number = 32'h2;
    //     else if (misalign_load)
    //         trap_number = 32'h4;
    //     else if (misalign_store)
    //         trap_number = 32'h6;
    //     else if (invalid_csr_write)
    //         trap_number = 32'h2;
    //     else if (ecall_trig)
    //         trap_number = 32'hB;
    //     else if (ebreak_trig)
    //         trap_number = 32'h3;
    //     else if (global_enable && (mie_csr & mip_csr)) begin
    //         logic [31:0] intr_triggered;

    //         intr_triggered = mie_csr & mip_csr;

    //         priority case (1'b1)
    //             intr_triggered[ 0]: trap_number = {1'b1, 26'b0, 5'h00};
    //             intr_triggered[ 1]: trap_number = {1'b1, 26'b0, 5'h01};
    //             intr_triggered[ 2]: trap_number = {1'b1, 26'b0, 5'h02};
    //             intr_triggered[ 3]: trap_number = {1'b1, 26'b0, 5'h03};
    //             intr_triggered[ 4]: trap_number = {1'b1, 26'b0, 5'h04};
    //             intr_triggered[ 5]: trap_number = {1'b1, 26'b0, 5'h05};
    //             intr_triggered[ 6]: trap_number = {1'b1, 26'b0, 5'h06};
    //             intr_triggered[ 7]: trap_number = {1'b1, 26'b0, 5'h07};
    //             intr_triggered[ 8]: trap_number = {1'b1, 26'b0, 5'h08};
    //             intr_triggered[ 9]: trap_number = {1'b1, 26'b0, 5'h09};
    //             intr_triggered[10]: trap_number = {1'b1, 26'b0, 5'h0A};
    //             intr_triggered[11]: trap_number = {1'b1, 26'b0, 5'h0B};
    //             intr_triggered[12]: trap_number = {1'b1, 26'b0, 5'h0C};
    //             intr_triggered[13]: trap_number = {1'b1, 26'b0, 5'h0D};
    //             intr_triggered[14]: trap_number = {1'b1, 26'b0, 5'h0E};
    //             intr_triggered[15]: trap_number = {1'b1, 26'b0, 5'h0F};
    //             intr_triggered[16]: trap_number = {1'b1, 26'b0, 5'h10};
    //             intr_triggered[17]: trap_number = {1'b1, 26'b0, 5'h11};
    //             intr_triggered[18]: trap_number = {1'b1, 26'b0, 5'h12};
    //             intr_triggered[19]: trap_number = {1'b1, 26'b0, 5'h13};
    //             intr_triggered[20]: trap_number = {1'b1, 26'b0, 5'h14};
    //             intr_triggered[21]: trap_number = {1'b1, 26'b0, 5'h15};
    //             intr_triggered[22]: trap_number = {1'b1, 26'b0, 5'h16};
    //             intr_triggered[23]: trap_number = {1'b1, 26'b0, 5'h17};
    //             intr_triggered[24]: trap_number = {1'b1, 26'b0, 5'h18};
    //             intr_triggered[25]: trap_number = {1'b1, 26'b0, 5'h19};
    //             intr_triggered[26]: trap_number = {1'b1, 26'b0, 5'h1A};
    //             intr_triggered[27]: trap_number = {1'b1, 26'b0, 5'h1B};
    //             intr_triggered[28]: trap_number = {1'b1, 26'b0, 5'h1C};
    //             intr_triggered[29]: trap_number = {1'b1, 26'b0, 5'h1D};
    //             intr_triggered[30]: trap_number = {1'b1, 26'b0, 5'h1E};
    //             intr_triggered[31]: trap_number = {1'b1, 26'b0, 5'h1F};
    //             default: trap_number = 32'bX;
    //         endcase

    //     end
    //     else
    //         trap_number = 32'b0;
    // end


    // always_comb begin : trap_pc_set
    //     if (misalign_jump)
    //         trap_pc = ex_pc;
    //     else if (invalid_instr)
    //         trap_pc = ex_pc;
    //     else if (misalign_load)
    //         trap_pc = ex_pc;
    //     else if (misalign_store)
    //         trap_pc = ex_pc;
    //     else if (invalid_csr_write)
    //         trap_pc = ex_pc;
    //     else if (ecall_trig)
    //         trap_pc = ex_pc;
    //     else if (ebreak_trig)
    //         trap_pc = ex_pc;
    //     else if (global_enable && (mie_csr & mip_csr))
    //         trap_pc = ex_pc_next;
    //     else
    //         trap_pc = 32'bX;
    // end


    // always_comb begin : trap_value_set
    //     if (misalign_jump)
    //         trap_value = ex_pc_target;
    //     else if (invalid_instr)
    //         trap_value = ex_instr;
    //     else if (misalign_load)
    //         trap_value = ex_alu_result;
    //     else if (misalign_store)
    //         trap_value = ex_alu_result;
    //     else if (ebreak_trig)
    //         trap_value = ex_pc;
    //     else
    //         trap_value = 32'b0;
    // end
    

endmodule