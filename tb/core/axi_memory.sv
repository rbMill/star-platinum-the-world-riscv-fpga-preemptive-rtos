// Simple memory for the full-core test. One read and one write at a time.
// ROM at 0x0000_0000 (program), RAM at 0x0200_0000. Writes elsewhere are only reported.
module axi_memory #(
    parameter         LATENCY = 2,
    parameter         WORDS   = 4096,
    parameter         PROGRAM = "core_timer.mem"
) (
    axi_if            bus,
    input  logic      clock,
    input  logic      reset_n,
    output logic        write_seen,      // 1 for one clock after each write
    output logic [31:0] write_address
);
    logic [31:0] rom [0:WORDS-1];
    logic [31:0] ram [0:WORDS-1];

    logic        reading, w_addr, w_done;
    logic [31:0] raddr, waddr;
    logic [ 7:0] beats, rwait;

    initial begin
        for (int i = 0; i < WORDS; i++) begin rom[i] = 32'h0000_0013; ram[i] = 32'b0; end
        $readmemh(PROGRAM, rom);
    end

    assign bus.axi_arready = ~reading;
    assign bus.axi_rvalid  = reading & (rwait == 0);
    assign bus.axi_rlast   = (beats == 0);
    assign bus.axi_rresp   = 2'b0;
    assign bus.axi_awready = ~w_addr;
    assign bus.axi_wready  = w_addr & ~w_done;
    assign bus.axi_bvalid  = w_done;
    assign bus.axi_bresp   = 2'b0;

    always_comb begin
        case (raddr[31:24])
            8'h00:   bus.axi_rdata = rom[raddr[2 +: $clog2(WORDS)]];
            8'h02:   bus.axi_rdata = ram[raddr[2 +: $clog2(WORDS)]];
            default: bus.axi_rdata = 32'b0;
        endcase
    end

    always @(posedge clock) begin
        write_seen <= 1'b0;
        if (~reset_n) begin
            reading <= 1'b0;  w_addr <= 1'b0;  w_done <= 1'b0;
            raddr <= 32'b0;   beats <= 8'b0;   rwait <= 8'b0;
            waddr <= 32'b0;   write_address <= 32'b0;
            bus.axi_rid <= 8'b0;  bus.axi_bid <= 8'b0;
        end
        else begin
            if (~reading) begin
                if (bus.axi_arvalid) begin
                    reading <= 1'b1;
                    raddr   <= bus.axi_araddr;
                    beats   <= bus.axi_arlen;
                    rwait   <= LATENCY;
                    bus.axi_rid <= bus.axi_arid;
                end
            end
            else if (rwait != 0) rwait <= rwait - 1'b1;
            else if (bus.axi_rready) begin
                raddr <= raddr + 4;
                beats <= beats - 1'b1;
                if (beats == 0) reading <= 1'b0;
            end

            if (~w_addr) begin
                if (bus.axi_awvalid) begin
                    w_addr <= 1'b1;
                    waddr  <= bus.axi_awaddr;
                    bus.axi_bid <= bus.axi_awid;
                end
            end
            else if (~w_done) begin
                if (bus.axi_wvalid) begin
                    if (waddr[31:24] == 8'h02)
                        for (int b = 0; b < 4; b++)
                            if (bus.axi_wstrb[b]) ram[waddr[2 +: $clog2(WORDS)]][8*b +: 8] <= bus.axi_wdata[8*b +: 8];
                    waddr         <= waddr + 4;
                    write_seen    <= 1'b1;
                    write_address <= waddr;
                    if (bus.axi_wlast) w_done <= 1'b1;
                end
            end
            else if (bus.axi_bready) begin
                w_done <= 1'b0;
                w_addr <= 1'b0;
            end
        end
    end
endmodule
