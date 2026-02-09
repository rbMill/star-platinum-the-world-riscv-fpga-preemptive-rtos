module fetch_top (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           if_stall,
    input   logic           id_stall,
    input   logic           id_flush,
    input   logic           ex_pc_src,
    input   logic   [31:0]  ex_pc_target,
    output  logic   [31:0]  if_pc,
    output  logic   [31:0]  id_pc,
    output  logic   [31:0]  id_pc_next
);

    logic   [31:0]  pc_addr;
    logic   [31:0]  if_pc_next;


    program_counter pc  (.*);
    fetch_obuffer   buffer  (.*);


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