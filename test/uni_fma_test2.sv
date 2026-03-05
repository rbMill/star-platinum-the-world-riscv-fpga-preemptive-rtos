`ifdef VERILATOR
    `include "include/param.sv"
    `include "include/typedefs.sv"
    `include "src/alu_operators/uni_fma.sv"
    `include "test/func_coverage/uni_fma_cov_pkg.sv"
    `include "test/scoreboard/uni_fma_score_pkg.sv"
`endif

module uni_fma_test2;
    
    bit         clk;
    bit         rst_n;
    bit         valid_i;
    bit [63:0]  opa_i;
    bit [63:0]  opb_i;
    bit [63:0]  opc_i;
    bit [ 4:0]  ctrl_i;
    rm_t        rm_i;
    bit [63:0]  out_o;
    bit         valid_o;
    bit         of_o;
    bit         uf_o;
    bit         nx_o;
    bit         nv_o;

    // Module Instances
    uni_fma dut (   .clk(clk),
                    .rst_n(rst_n),
                    .valid_i(valid_i),
                    .opa_i(opa_i),
                    .opb_i(opb_i),
                    .opc_i(opc_i),
                    .ctrl_i(ctrl_i),
                    .rm_i(rm_i),
                    .out_o(out_o),
                    .valid_o(valid_o),
                    .of_o(of_o),
                    .uf_o(uf_o),
                    .nx_o(nx_o),
                    .nv_o(nv_o)
                    );

    initial begin
        clk = 0;
        forever #1 clk = ~clk;
    end

    initial begin
        $dumpfile("uni_fma2.vcd");
        $dumpvars(0, dut);
    end

    initial begin
        rst_n   = 0;
        opa_i   = 0;
        opb_i   = 0;
        opc_i   = 0;
        ctrl_i  = 0;
        rm_i    = RNE;
        @(posedge clk);
        rst_n   = 1;

        repeat (100) begin
            valid_i = 1;
            random();
            ctrl_i  = 5'b00111;

            repeat (6) @(posedge clk);
            if (1'($random)) begin
                valid_i = 0;
                repeat ($urandom_range(5)) begin
                    if (1'($random)) random();
                    @(posedge clk);
                end
            end
        end

        $finish();
    end

    task automatic random;
        uni_fma_test2.opa_i   = {2{$urandom}};
        uni_fma_test2.opb_i   = {2{$urandom}};
        uni_fma_test2.opc_i   = {2{$urandom}};
    endtask //automatic

endmodule