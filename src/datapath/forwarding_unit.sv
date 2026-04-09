module forwarding_unit (
    input   logic           ex_fp_mode_rs1,
    input   logic           ex_fp_mode_rs2,
    input   logic   [4:0]   ex_read_addr1,
    input   logic   [4:0]   ex_read_addr2,
    input   logic   [4:0]   ex_read_addr3,
    input   logic           mm_int_store,
    input   logic           mm_fp_store,
    input   logic   [4:0]   mm_return_addr,
    input   logic           wb_int_store,
    input   logic           wb_fp_store,
    input   logic   [4:0]   wb_return_addr,
    output  logic   [1:0]   ex_fwd_sel1,
    output  logic   [1:0]   ex_fwd_sel2,
    output  logic   [1:0]   ex_fwd_sel3
);


    always_comb begin : fwd_sel1_update
        if (~ex_fp_mode_rs1 & (ex_read_addr1 == 0))
            ex_fwd_sel1 = 2'b00;
        else if ((ex_fp_mode_rs1 ? mm_fp_store : mm_int_store) && (mm_return_addr == ex_read_addr1))
            ex_fwd_sel1 = 2'b01;
        else if ((ex_fp_mode_rs1 ? wb_fp_store : wb_int_store) && (wb_return_addr == ex_read_addr1))
            ex_fwd_sel1 = 2'b10;
        else
            ex_fwd_sel1 = 2'b00;
    end


    always_comb begin : fwd_sel2_update
        if (~ex_fp_mode_rs2 & (ex_read_addr2 == 0))
            ex_fwd_sel2 = 2'b00;
        else if ((ex_fp_mode_rs2 ? mm_fp_store : mm_int_store) && (mm_return_addr == ex_read_addr2))
            ex_fwd_sel2 = 2'b01;
        else if ((ex_fp_mode_rs2 ? wb_fp_store : wb_int_store) && (wb_return_addr == ex_read_addr2))
            ex_fwd_sel2 = 2'b10;
        else
            ex_fwd_sel2 = 2'b00;
    end


    always_comb begin : fwd_sel3_update
        if (mm_fp_store && (mm_return_addr == ex_read_addr3))
            ex_fwd_sel3 = 2'b01;
        else if (wb_fp_store && (wb_return_addr == ex_read_addr3))
            ex_fwd_sel3 = 2'b10;
        else
            ex_fwd_sel3 = 2'b00;
    end

    
endmodule