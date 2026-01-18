/*

    FROM: https://github.com/vlsicad/clock-divide-by-n.git

*/

module clockdiv #(parameter DIV = 10)
(   
    input   logic   clk,
    input   logic   rst_n,
    output  logic   nclk
);
 
    logic [31:0] pos_count;
    logic [31:0] neg_count;
    logic [31:0] r_nxt;
    logic [31:0] div_num = DIV;
 
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            pos_count <=0;
        else if (pos_count == div_num-1) 
            pos_count <= 0;
        else 
            pos_count <= pos_count +1;
    end
 
    always_ff @(negedge clk or negedge rst_n) begin
        if (!rst_n)
            neg_count <=0;
        else  if (neg_count == div_num-1) 
            neg_count <= 0;
        else 
            neg_count<= neg_count +1; 
    end
 
    always_comb nclk = ((pos_count > (div_num>>1)) | (neg_count > (div_num>>1))); 
     
endmodule