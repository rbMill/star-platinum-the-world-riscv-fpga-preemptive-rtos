module inst_cache #(
    parameter WORD_PER_LINE = 32,
    parameter LINES = 8
) (
    input   logic                   clock,
    input   logic                   reset_n,
    input   logic                   id_stall,
    input   logic                   id_flush,

    input   logic                   ex_fencei,

    input   logic   [31:0]          pc_addr,
    output  logic                   if_done,
    
    input   logic   [31:0]          axi_data    [0:WORD_PER_LINE-1],
    input   logic                   fetch_valid,
    output  logic   [31:0]          fetch_data
);

    logic   [31:0]  cache_lines [0:LINES-1][0:WORD_PER_LINE-1];

    logic   [LINES-1:0] active;
    logic   [LINES-1:0] tag_match;
    logic   [LINES-1:0] active_match;
    
    logic   [$clog2(LINES)-1:0] most_recent;
    logic   [$clog2(LINES)-1:0] least_recent;
    logic   [$clog2(LINES)-1:0] matched_line;

    logic   [$clog2(LINES)-1:0] mrecent_use [0:LINES-1];
    logic   [$clog2(LINES)-1:0] lrecent_use [0:LINES-1];

    logic   [31:$clog2(WORD_PER_LINE*4)]  prefix;
    logic   [31:$clog2(WORD_PER_LINE*4)]  tag [0:LINES-1];
    logic   [$clog2(WORD_PER_LINE*4)-1:2] index;

    logic   match_middle;


    genvar i;
    generate
        
        for (i = 0; i < LINES; i++) begin
            
            always_ff @( posedge clock ) begin : mrecent_use_update
                if (~reset_n)
                    mrecent_use[i] <= i - 1'b1;
                else if (id_stall)
                    mrecent_use[i] <= mrecent_use[i];
                else if (match_middle & matched_line == i)
                    mrecent_use[i] <= least_recent;
                else if (match_middle & most_recent == i)
                    mrecent_use[i] <= matched_line;
                // else if (matched_line == i)
                //     mrecent_use[i] <= least_recent;
                // else if ((i == most_recent) & (matched_line != i))
                //     mrecent_use[i] <= matched_line;
                else if (match_middle & lrecent_use[matched_line] == i)
                    mrecent_use[i] <= mrecent_use[matched_line];
            end

            always_ff @( posedge clock ) begin : lrecent_use_update
                if (~reset_n)
                    lrecent_use[i] <= i + 1'b1;
                else if (id_stall)
                    lrecent_use[i] <= lrecent_use[i];
                else if (match_middle & matched_line == i)
                    lrecent_use[i] <= most_recent;
                else if (match_middle & least_recent == i)
                    lrecent_use[i] <= matched_line;
                else if (match_middle & mrecent_use[matched_line] == i)
                    lrecent_use[i] <= lrecent_use[matched_line];
            end

            always_ff @( posedge clock ) begin : cache_lines_update
                if  ((least_recent == i) & fetch_valid)
                    cache_lines[i] <= axi_data;
            end

            always_ff @( posedge clock ) begin : tag_update
                if ((least_recent == i) & fetch_valid)
                    tag[i] <= prefix;
            end

            always_ff @( posedge clock ) begin : active_update
                if (~reset_n)
                    active[i] <= 1'b0;
                else if ((least_recent == i) & fetch_valid)
                    active[i] <= 1'b1;
                else if (id_stall)
                    active[i] <= active[i];
                else if (ex_fencei)
                    active[i] <= 1'b0;
            end

            assign tag_match[i] = prefix == tag[i];
        end

    endgenerate


    always_comb begin : comb_set
        active_match = active & tag_match;

        if (|active_match)
            for (int j = 0; j < LINES; j++) begin
                if (active_match[j]) begin
                    matched_line = ($clog2(LINES))'(j);
                    break;
                end
                else if (j == (LINES-1)) begin
                    matched_line = '1;
                    break;
                end
                else
                    matched_line = 'X;
            end
        else
            matched_line = '0;


        prefix = pc_addr[31:$clog2(WORD_PER_LINE*4)];
        index = pc_addr[$clog2(WORD_PER_LINE*4)-1:2];
        if_done = |active_match;
        match_middle = ~((matched_line == most_recent)| (matched_line == least_recent));
    end


    always_ff @( posedge clock ) begin : most_recent_update
        if (~reset_n)
            most_recent <= '0;
        else if (id_stall)
            most_recent <= most_recent;
        else
            most_recent <= matched_line;
    end


    always_ff @( posedge clock ) begin : least_recent_update
        if (~reset_n)
            least_recent <= '1;
        else if (id_stall)
            least_recent <= least_recent;
        else if (matched_line == least_recent)
            least_recent <= mrecent_use[least_recent];
    end


    always_ff @( posedge clock ) begin : fetch_data_update
        if (~reset_n)
            fetch_data <= 32'h0000_0013;
        else if (id_stall)
            fetch_data <= fetch_data;
        else if (id_flush)
            fetch_data <= 32'h0000_0013;
        else
            fetch_data <= cache_lines[matched_line][index];
    end

    
endmodule
