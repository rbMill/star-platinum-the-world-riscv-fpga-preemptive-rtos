module fetch_obuffer (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           id_stall,
    input   logic           id_flush,
    input   logic   [31:0]  if_pc,
    input   logic   [31:0]  if_pc_next,
    output  logic   [31:0]  id_pc,
    output  logic   [31:0]  id_pc_next
);


    always_ff @( posedge clock ) begin : pc_update
        if (~reset_n)
            id_pc <= 32'b0;
        else if (id_stall)
            id_pc <= id_pc;
        else if (id_flush)
            id_pc <= 32'b0;
        else
            id_pc <= if_pc;
    end


    always_ff @( posedge clock ) begin : pc_next_update
        if (~reset_n)
            id_pc_next <= 32'b0;
        else if (id_stall)
            id_pc_next <= id_pc_next;
        else if (id_flush)
            id_pc_next <= 32'b0;
        else
            id_pc_next <= if_pc_next;
    end

    
endmodule