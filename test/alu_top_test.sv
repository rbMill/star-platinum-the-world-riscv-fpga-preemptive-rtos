`ifdef VERILATOR
    `include "include/param.sv"
    `include "include/typedefs.sv"
    `include "src/datapath/execute/alu_top.sv"
`endif

module alu_top_test;
    
    bit         clk;
    bit         rst_n;
    bit         ack_i;
    bit         valid_i;
    bit [63:0]  opa_i;
    bit [63:0]  opb_i;
    bit [63:0]  opc_i;
    bit [ 4:0]  ctrl_i;
    rm_t        rm_i;
    bit [63:0]  out_o;
    bit [ 4:0]  flags_o;
    bit         valid_o;

    // Module Instances
    alu_top dut (   .clk(clk),
                    .rst_n(rst_n),
                    .ack_i(ack_i),
                    .fpdisable_i(0),
                    .valid_i(valid_i),
                    .opa_i(opa_i),
                    .opb_i(opb_i),
                    .opc_i(opc_i),
                    .ctrl_i(ctrl_i),
                    .opgroup_i(0),
                    .rm_i(rm_i),
                    .drm_i(rm_i),
                    .out_o(out_o),
                    .valid_o(valid_o),
                    .flags_o(flags_o));

    initial begin
        clk = 0;
        forever #1 clk = ~clk;
    end

    initial begin
        $dumpfile("alu_top.vcd");
        $dumpvars(0, dut);
    end

    initial begin
        rst_n   = 0;
        ack_i   = 0;
        opa_i   = 0;
        opb_i   = 0;
        opc_i   = 0;
        ctrl_i  = 0;
        rm_i    = RNE;
        @(posedge clk);
        rst_n   = 1;

        for (int i = 0; i <4; i++ ) begin
            
            @(posedge clk);
            rst_n   = 0;
            @(posedge clk);
            @(posedge clk);
            @(posedge clk);
            @(posedge clk);
            @(posedge clk);
            rst_n   = 1;            

            repeat (100) begin
                valid_i = 1;
                random(i inside {[0:2]});
                // ctrl_i  = 5'b00111;
                case (i)
                    0: ctrl_i  = 5'b01011;  // MULU - 2
                    1: ctrl_i  = 5'b01001;  // MULH - 3
                    2: ctrl_i  = 5'b00000;  // ADD  - 1
                    3: ctrl_i  = 5'b10100;  // FMADD- 6
                endcase

                if (ctrl_i == 5'b01011) begin
                    repeat (2) @(posedge clk);
                    if (valid_o) ack_i = 1;
                    @(posedge clk);
                    ack_i = 0;
                end
                else if (ctrl_i[4:2] == 3'b010) begin
                    repeat (3) @(posedge clk);
                    if (valid_o) ack_i = 1;
                    @(posedge clk);
                    ack_i = 0;
                end
                else if (ctrl_i[4:2] == 3'b000 || ctrl_i[4:3] == 2'b11) begin
                    repeat (1) @(posedge clk);
                    if (valid_o) ack_i = 1;
                    repeat ($urandom_range(3)) @(posedge clk);
                    ack_i = 0;
                end
                else begin
                    repeat (6) @(posedge clk);
                    @(posedge clk);
                    if (1'($random) && valid_o) ack_i = 1;
                    @(posedge clk);
                    ack_i = 0;
                end
                if (1'($random)) begin
                    valid_i = 0;
                    repeat ($urandom_range(5)) begin
                        if (1'($random)) random(i inside {[0:2]});
                        @(posedge clk);
                    end
                end
            end
        end

        $finish();
    end
    //INTEGER MULTIPLICATION TESTING
    bit [31:0] ref_result;
    longint signed signed_prod;
    int unsigned signed_a;
    longint unsigned unsigned_prod;
    initial begin
        forever begin
            @(negedge clk);
            if (valid_i == 1) begin
                case (ctrl_i) inside
                    5'b00000 : ref_result      = opa_i[31:0] + opb_i[31:0];
                    5'b01001 : begin
                        signed_prod     = $signed(opa_i[31:0]) * $signed(opb_i[31:0]);
                        ref_result      = signed_prod[63:32];
                    end
                    5'b01011 : begin
                        unsigned_prod   = opa_i[31:0] * opb_i[31:0];
                        ref_result      = unsigned_prod[63:32];
                    end
                    default: ref_result = 0;
                endcase
            end
        end
    end

    initial begin
        forever begin
            @(negedge clk);
            if (valid_o && ctrl_i inside {5'b00000, 5'b01001, 5'b01011}) begin
                assert (out_o[31:0] == ref_result) begin
                end
                else begin
                    $display("OpA   : %b", opa_i[31:0]);
                    $display("OpB   : %b", opb_i[31:0]);
                    $display("Ctrl  : %b", ctrl_i);
                    $display("DutOut: %b", out_o);
                    $display("RefOut: %b\n", ref_result);
                end
            end
        end
    end

    task automatic random (input bit isInt = 1);
        alu_top_test.opa_i = isInt ? $random : {2{$urandom}};
        alu_top_test.opb_i = isInt ? $random : {2{$urandom}};
        alu_top_test.opc_i = isInt ? $random : {2{$urandom}};
    endtask //automatic

endmodule