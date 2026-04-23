module alu_mem #(
    parameter TESTNUM_EXP = 10  // For 1024 Test Inputs 
)(
    input   logic                       clk,
    input   logic                       rst_n,
    input   logic                       done_check_i,
    input   logic                       done_test_i,
    input   logic                       ack_i,
    input   logic                       alu_valid_out_i,
    input   logic [ TESTNUM_EXP-1 : 0 ] addr_i,
    output  logic [             4 : 0 ] ctrl_o, 
    output  logic [             1 : 0 ] opgroup_o, 
    output  logic [             2 : 0 ] rm_o, 
    output  logic [             2 : 0 ] drm_o, 
    output  logic [            63 : 0 ] opa_o, 
    output  logic [            63 : 0 ] opb_o, 
    output  logic [            63 : 0 ] opc_o, 
    output  logic [            63 : 0 ] exp_out_o,
    output  logic [             4 : 0 ] exp_flags_o,
    output  logic                       valid_input_o
);


    `ifdef VERILATOR

        logic [279:0] alu_rom        [0:(2**TESTNUM_EXP-1)];
 
        initial begin
            $readmemh("src/alu_fpga/mem_files/alu_mem.txt", alu_rom);
        end

        always_ff @( posedge clk ) begin : REGISTERED_OPERANDS
            if (!rst_n) begin
                opa_o <= alu_rom[0][ 63 -: 64];
                opb_o <= alu_rom[0][127 -: 64];
                opc_o <= alu_rom[0][191 -: 64];
            end
            else begin
                opa_o <= alu_rom[addr_i][ 63 -: 64];
                opb_o <= alu_rom[addr_i][127 -: 64];
                opc_o <= alu_rom[addr_i][191 -: 64];
            end
        end

        always_ff @( posedge clk ) begin : REGISTERED_EXPOUT
            if (!rst_n) begin
                exp_out_o <= alu_rom[0][255 -: 64];
            end
            else begin
                exp_out_o <= alu_rom[addr_i][255 -: 64];
            end
        end

        always_ff @( posedge clk ) begin : REGISTERED_EXP_FLAGS
            if (!rst_n) begin
                exp_flags_o <= alu_rom[0][256 +: 5];
            end
            else begin
                exp_flags_o <= alu_rom[addr_i][256 +: 5];
            end
        end

        always_ff @( posedge clk ) begin : REGISTERED_CONTROLS
            if (!rst_n) begin
                ctrl_o      <= alu_rom[0][276:272];
                opgroup_o   <= alu_rom[0][271:270];
                rm_o        <= alu_rom[0][269:267];
                drm_o       <= alu_rom[0][266:264];
            end
            else begin
                ctrl_o      <= alu_rom[addr_i][276:272];
                opgroup_o   <= alu_rom[addr_i][271:270];
                rm_o        <= alu_rom[addr_i][269:267];
                drm_o       <= alu_rom[addr_i][266:264];
            end
        end

    `else

        logic [279:0] mem_out;
        alu_memory alu_memory (
            .clock  (clk),
            .address(addr_i),
            .q      (mem_out)
        );

        always_comb begin : MEM_OUTPUT
            opa_o       = mem_out[ 63 -: 64];
            opb_o       = mem_out[127 -: 64];
            opc_o       = mem_out[191 -: 64];
            exp_out_o   = mem_out[255 -: 64];
            exp_flags_o = mem_out[256 +: 5];
            ctrl_o      = mem_out[276:272];
            opgroup_o   = mem_out[271:270];
            rm_o        = mem_out[269:267];
            drm_o       = mem_out[266:264];
        end

    `endif

    logic prev_rst;
    always_ff @( posedge clk ) begin : PREVIOUS_RESET
        prev_rst <= rst_n;
    end

    always_ff @( posedge clk ) begin : VALID_OUTPUT
        if (!rst_n | done_test_i ) begin
            valid_input_o <= 0;
        end
        else begin
            valid_input_o <= ~alu_valid_out_i;
        end
    end

endmodule
