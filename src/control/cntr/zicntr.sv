module zicntr (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           wb_valid,
    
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
    output  logic   [31:0]  mcycle,
    output  logic   [31:0]  minstret,

    output  logic   [31:0]  rdcycle_h,
    output  logic   [31:0]  rdtime_h,
    output  logic   [31:0]  rdinstret_h,
    output  logic   [31:0]  rdcycle,
    output  logic   [31:0]  rdtime,
    output  logic   [31:0]  rdinstret
);
    // COUNTERS -------------------------------------------------------------------------------------------
    logic [63:0] cycle;
    logic [63:0] instret;

    always_ff @( posedge clock ) begin : cycle_and_time_cntr
        if (~reset_n) begin
            cycle <= 64'd0;
        end
        else if (cycle_inhibit) begin
            cycle <= cycle;
        end
        else begin
            cycle <= cycle + 1'b1;
        end
    end

    always_ff @( posedge clock ) begin : instret_cntr
        if (~reset_n) begin
            instret <= 64'd0;
        end
        else if (instret_inhibit) begin
            instret <= instret;
        end
        else if (wb_valid) begin
            instret <= instret + 1'b1;
        end
    end
    
    always_ff @( posedge clock ) begin : instret_cntr
        if (~reset_n) begin
            instret <= 64'd0;
        end
        else if (wb_valid) begin
            instret <= instret + 1'b1;
        end
        else begin
            instret <= instret;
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
                2'b01  : mcycle <=  mcycle_in;
                2'b10  : mcycle <=  mcycle_in | mcycle;
                2'b11  : mcycle <= ~mcycle_in & mcycle;
                default: mcycle <= mcycle;
            endcase
        end
        else begin
            mcycle <= cycle[31:0]
        end
    end

    always_ff @( posedge clock ) begin : cycleh_update
        if (~reset_n) begin
            mcycle_h <= 64'd0;
        end
        else if (mm_stall) begin
            mcycle_h <= mcycle_h;
        end
        else if (mcycleh_active) begin
            case (mcycleh_op)
                2'b01  : mcycle_h <=  mcycleh_in;
                2'b10  : mcycle_h <=  mcycleh_in | mcycle_h;
                2'b11  : mcycle_h <= ~mcycleh_in & mcycle_h;
                default: mcycle_h <= mcycle_h;
            endcase
        end
        else begin
            mcycle <= cycle[63:32]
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
                2'b01  : minstret <=  minstret_in;
                2'b10  : minstret <=  minstret_in | minstret;
                2'b11  : minstret <= ~minstret_in & minstret;
                default: minstret <= minstret;
            endcase
        end
        else begin
            minstret <= instret[31:0]
        end
    end

    always_ff @( posedge clock ) begin : instreth_update
        if (~reset_n) begin
            minstret_h <= 64'd0;
        end
        else if (mm_stall) begin
            minstret_h <= minstret_h;
        end
        else if (minstreth_active) begin
            case (minstreth_op)
                2'b01  : minstret_h <=  minstreth_in;
                2'b10  : minstret_h <=  minstreth_in | minstret_h;
                2'b11  : minstret_h <= ~minstreth_in & minstret_h;
                default: minstret_h <= minstret_h;
            endcase
        end
        else begin
            minstret_h <= instret[63:32]
        end
    end

    // RD OUTPUT ---------------------------------------------------------------------------
    always_comb begin : OUTPUT
        rdcycle_h = cycle[63:32];
        rdtime_h = time_buf[63:32];
        rdinstret_h = instret[63:32];
        rdcycle = cycle[31:0];
        rdtime = time_buf[31:0];
        rdinstret = instret[31:0];
    end
endmodule