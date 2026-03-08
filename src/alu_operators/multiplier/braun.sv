`ifdef VERILATOR
    `include "src/alu_operators/ha.sv"
    `include "src/alu_operators/fa.sv"
    `include "src/alu_operators/mux2x1.sv"
`endif

module braun #(
    parameter DWIDTH = 78
)(
    input   logic [  DWIDTH-1:0] opa_i,
    input   logic [  DWIDTH-1:0] opb_i,
    output  logic [2*DWIDTH-1:0] prod_o
);

    logic [DWIDTH-1:0]a,b;
    logic [2*DWIDTH-1:0]p;

    assign a = opa_i;
    assign b = opb_i;
    assign prod_o = p;

//AND GATE CONNECTIONS
	genvar i, j;
	logic [DWIDTH-1:0] partial [DWIDTH-1:0];
    
	generate
    	for (i = 0; i < DWIDTH; i = i + 1) begin
        	for (j = 0; j < DWIDTH; j = j + 1) begin
            	and (partial[i][j], a[j], b[i]);
        	end
    	end
    endgenerate
    
    logic [DWIDTH-2:0] s [DWIDTH-1:0];
    logic [DWIDTH-2:0] c [DWIDTH-1:0];
    logic [DWIDTH-2:0] m [DWIDTH-2:0];
    logic [DWIDTH-2:0] ca;
    
    assign p[0] = partial[0][0];
    
    generate
    
        for (i = 1; i < DWIDTH; i = i + 1)
        begin
            ha ha1 (partial[0][i], partial[1][i - 1], s[0][i - 1], c[0][i - 1]);
            mux2x1 m1 ({s[0][i - 1], partial[0][i]}, m[0][i - 1], a[i - 1]);
        end
        
        for (i = 1; i < DWIDTH-1; i = i + 1)
        begin
        
            for (j = 0; j < DWIDTH-2; j = j + 1)
            begin
                fa fa1 (partial[i + 1][j], m[i - 1][j + 1], c[i - 1][j], s[i][j], c[i][j]);
                mux2x1 m2 ({s[i][j], m[i - 1][j + 1]}, m[i][j], a[j]);
            end
            
            fa fa2 (c[i - 1][DWIDTH-2], partial[i][DWIDTH-1], partial[i + 1][DWIDTH-2], s[i][DWIDTH-2], c[i][DWIDTH-2]);
            mux2x1 m3 ({s[i][DWIDTH-2], partial[i][DWIDTH - 1]}, m[i][DWIDTH-2], a[DWIDTH-2]);
            
        end
        
        for (i = 0; i < DWIDTH - 1; i = i + 1)
        begin
            and (ca[i], c[DWIDTH-2][i], a[i]);
        end
        
        ha ha2 (m[DWIDTH-2][1], ca[0], s[DWIDTH-1][0], c[DWIDTH-1][0]);
        
        for (i = 1; i < DWIDTH-2; i = i + 1)
        begin
            fa fa3 (m[DWIDTH-2][i + 1], ca[i], c[DWIDTH-1][i - 1], s[DWIDTH-1][i], c[DWIDTH-1][i]);
        end
        
        for (i = 0; i < DWIDTH-1; i = i + 1)
        begin
            assign p[i + 1] = m[i][0];
        end
        
        fa fa4 (partial[DWIDTH-1][DWIDTH-1], ca[DWIDTH-2], c[DWIDTH-1][DWIDTH-3], s[DWIDTH-1][DWIDTH-2], c[DWIDTH-1][DWIDTH-2]);
    
        assign p[2*DWIDTH-1:DWIDTH] = {c[DWIDTH-1][DWIDTH-2], s[DWIDTH-1]};
    
    endgenerate
    
endmodule
