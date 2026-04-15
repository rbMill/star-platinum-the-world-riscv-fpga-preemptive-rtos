module fetch_top #(
    parameter logic [7:0]   AXI_ID = 8'b0
) (
    axi_if  bus,

    input   logic           clock,
    input   logic           reset_n,
    input   logic           if_stall,
    input   logic           id_stall,
    input   logic           id_flush,
    input   logic           ex_pc_src,
    input   logic           ex_fencei,
    input   logic   [31:0]  ex_pc_next,
    input   logic   [31:0]  ex_pc_target,
    input   logic           ex_fencei,
    output  logic           if_done,
    output  logic   [31:0]  id_pc,
    output  logic   [31:0]  id_pc_next,
    output  logic   [31:0]  id_instr,

    input   logic           trap_trig,
    input   logic   [31:0]  trap_number,
    input   logic           mode_vector,
    input   logic   [31:0]  mtvec_csr,

    input   logic           mret_trig,
    input   logic   [31:0]  mepc_csr
);

    logic   [31:0]  if_pc;

    logic   [31:0]  pc_addr;
    logic   [31:0]  if_pc_next;


    program_counter pc  (.*);
    fetch_obuffer   buffer  (.*);

    fetch_block #(
        .AXI_ID (AXI_ID)
    ) instr_fetch (
        .*,
        .fetch_addr     (if_pc[31:0]),
        .fetch_data     (id_instr),
        .fetch_valid    (if_done)
    );


    mux2 #(
        .DATA_WIDTH (32)
    ) pc_src (
        .sel    (ex_pc_src),
        .src0   (if_pc_next),
        .src1   (ex_pc_target),
        .mux_out(pc_addr)
    );


    assign if_pc_next = if_pc + 32'h4;

    
endmodule