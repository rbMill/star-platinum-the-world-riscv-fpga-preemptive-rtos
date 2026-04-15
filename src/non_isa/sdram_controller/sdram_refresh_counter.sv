module sdram_refresh_counter #(
    parameter ROW_COUNT = 8192,
    parameter tREF_MS = 64,

    parameter [63:0] CLK_FREQ = 100_000_000
) (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           reset_refresh_counter,
    output  logic           refresh_required
);

    localparam [9:0] REFRESH_COUNT = 10'(CLK_FREQ * (tREF_MS - 4) / 1000 / ROW_COUNT);

    logic [9:0] refresh_cntr;

    
    always_ff @( posedge clock ) begin : refresh_cntr_update
        if (~reset_n | reset_refresh_counter)
            refresh_cntr <= REFRESH_COUNT;
        else if (|refresh_cntr)
            refresh_cntr <= refresh_cntr - 1'b1;
    end


    always_comb begin : refresh_required_set
        refresh_required = ~|refresh_cntr;
    end

    
endmodule