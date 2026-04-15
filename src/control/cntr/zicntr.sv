module zicntr (
    input   logic           clock,
    input   logic           instret_in,
    input   logic           reset_n,
    output  logic   [31:0]  rdcycle_h,
    output  logic   [31:0]  rdtime_h,
    output  logic   [31:0]  rdinstret_h,
    output  logic   [31:0]  rdcycle,
    output  logic   [31:0]  rdtime,
    output  logic   [31:0]  rdinstret,
);
    
    logic   [63:0]  cycle;
    logic   [63:0]  time_buf;
    logic   [63:0]  instret;
    always_ff @( posedge clock ) begin : CYCLE_AND_TIME
        if (~reset_n) begin
            cycle <= 64'd0;
            time_buf <= 64'd0;
        end
        else begin
            cycle <= cycle + 1'b1;
            time_buf <= time_buf + 1'b1;
        end
    end

    always_ff @( posedge instret_in ) begin : INSTRET
        if (~reset_n) begin
            instret <= 64'd0;
        end
        else begin
            instret <= instret + 1'b1;
        end
    end

    always_comb begin : OUTPUT
        rdcycle_h = cycle[63:32];
        rdtime_h = time_buf[63:32];
        rdinstret_h = instret[63:32];
        rdcycle = cycle[31:0];
        rdtime = time_buf[31:0];
        rdinstret = instret[31:0];
    end
endmodule