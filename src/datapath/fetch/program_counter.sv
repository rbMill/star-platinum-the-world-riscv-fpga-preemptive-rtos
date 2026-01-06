module program_counter (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           if_stall,
    input   logic   [31:0]  pc_addr,
    output  logic   [31:0]  if_pc
);


    always_ff @( posedge clock ) begin : pc_update
        if (~reset_n)
            if_pc <= 32'b0;
        else if (~if_stall)
            if_pc <= pc_addr;
    end


endmodule