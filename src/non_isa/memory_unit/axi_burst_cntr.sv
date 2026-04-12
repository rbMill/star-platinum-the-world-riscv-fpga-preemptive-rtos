module axi_burst_cntr (
    input   logic               axi_clock,
    input   logic               axi_reset_n,

    input   logic               count_reset,
    input   logic   [7:0]       count_ref,

    input   logic               count_increment,
    
    output  logic   [7:0]       count,
    output  logic   [7:0]       next_count,
    output  logic               count_match,
    output  logic               next_count_match
);

    always_comb begin : next_count_set
        if (count_reset)
            next_count = 8'b0;
        else if (count_increment)
            next_count = count + 1'b1;
        else
            next_count = count;
    end


    always_comb begin : next_burst_zero_set
        next_count_match = (next_count == count_ref);
    end


    always_ff @( posedge axi_clock ) begin : count_update
        if (~axi_reset_n)
            count <= 8'b0;
        else
            count <= next_count;
    end


    always_ff @( posedge axi_clock ) begin : burst_zero_update
        if (~axi_reset_n)
            count_match <= 1'b0;
        else
            count_match <= next_count_match;
    end
    
endmodule