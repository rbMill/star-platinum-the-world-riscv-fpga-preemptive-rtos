module zicntr (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           wb_valid,
    input   logic   [63:0]  mtime,
    
    input   logic           mcycle_active,
    input   logic   [31:0]  mcycle_in,
    input   logic   [ 1:0]  mcycle_op,

    input   logic           mcycleh_active,
    input   logic   [31:0]  mcycleh_in,
    input   logic   [ 1:0]  mcycleh_op,

    input   logic           minstret_active,
    input   logic   [31:0]  minstret_in,
    input   logic   [ 1:0]  minstret_op,

    input   logic           minstreth_active,
    input   logic   [31:0]  minstreth_in,
    input   logic   [ 1:0]  minstreth_op,

    input   logic           cycle_inhibit,
    input   logic           instret_inhibit,

    output  logic   [31:0]  mcycle_h,
    output  logic   [31:0]  minstret_h,
    output  logic   [63:0]  mcycle,
    output  logic   [63:0]  minstret,

    output  logic   [31:0]  rdcycle_h,
    output  logic   [31:0]  rdtime_h,
    output  logic   [31:0]  rdinstret_h,
    output  logic   [31:0]  rdcycle,
    output  logic   [31:0]  rdtime,
    output  logic   [31:0]  rdinstret
);

    // TIME COUNTER --------------------------------------------------------------------------------------
    logic [63:0] time_buf;
    always_ff @( posedge clock ) begin : time_cntr
        if (~reset_n) begin
            time_buf <= 64'd0;
        end
        else if (mtime) begin
            time_buf <= time_buf + 1'b1;
        end
    end
    //MCYCLE UPDATE ----------------------------------------------------------------------------------------
    always_ff @( posedge clock ) begin : cycle_update
        if (~reset_n) begin
            mcycle <= 64'd0;
        end
        else if (mm_stall) begin
            mcycle <= mcycle;
        end
        else if (mcycle_active) begin
            case (mcycle_op)
                2'b01  : mcycle[31:0] <=  mcycle_in;
                2'b10  : mcycle[31:0] <=  mcycle_in | mcycle[31:0];
                2'b11  : mcycle[31:0] <= ~mcycle_in & mcycle[31:0];
                default: mcycle[31:0] <= mcycle[31:0];
            endcase
        end
        else if (mcycleh_active) begin
            case (mcycleh_op)
                2'b01  : mcycle[63:32] <=  mcycleh_in;
                2'b10  : mcycle[63:32] <=  mcycleh_in | mcycle[63:32];
                2'b11  : mcycle[63:32] <= ~mcycleh_in & mcycle[63:32];
                default: mcycle[63:32] <= mcycle[63:32];
            endcase
        end
        else begin
            mcycle <= mcycle + 1'b1;
        end
    end 

    //MINSTRET UPDATE -----------------------------------------------------------------------------------------
    always_ff @( posedge clock ) begin : instret_update
        if (~reset_n) begin
            minstret <= 64'd0;
        end
        else if (mm_stall) begin
            minstret <= minstret;
        end
        else if (minstret_active) begin 
            case (minstret_op)
                2'b01  : minstret[31:0] <=  minstret_in;
                2'b10  : minstret[31:0] <=  minstret_in | minstret[31:0];
                2'b11  : minstret[31:0] <= ~minstret_in & minstret[31:0];
                default: minstret[31:0] <= minstret[31:0];
            endcase
        end
        else if (minstreth_active) begin
            case (minstreth_op)
                2'b01  : minstret[63:32] <=  minstreth_in;
                2'b10  : minstret[63:32] <=  minstreth_in | minstret[63:32];
                2'b11  : minstret[63:32] <= ~minstreth_in & minstret[63:32];
                default: minstret[63:32] <= minstret[63:32];
            endcase
        end
        else if (wb_valid) begin
            minstret <= minstret + 1'b1;
        end
    end

    // RD OUTPUT ---------------------------------------------------------------------------
    always_comb begin : OUTPUT
        rdcycle_h = mcycle[63:32];
        rdtime_h = time_buf[63:32];
        rdinstret_h = minstret[63:32];
        rdcycle = mcycle[31:0];
        rdtime = time_buf[31:0];
        rdinstret = instret[31:0];
    end
endmodule