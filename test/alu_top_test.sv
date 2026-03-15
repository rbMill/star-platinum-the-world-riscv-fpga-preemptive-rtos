import uni_fma_cov_pkg::*;
import uni_fma_score_pkg::*;
import param::*;
import typedefs::dataformat_t;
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
    bit [ 1:0]  opgroup_i;
    bit [63:0]  out_o;
    bit [ 4:0]  flags_o;
    bit         valid_o;

    // Classes
    uni_fma_cov cov = new();
    uni_fma_score score = new();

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
                    .opgroup_i(opgroup_i),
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
        opgroup_i = 0;
        rm_i    = RNE;
        @(posedge clk);
        rst_n   = 1;

        for (int i = 7; i < 8; i++ ) begin         

            cov.constraint_mode(0);
            case (i)
                0 : cov.int_comp.constraint_mode(1);
                1 : cov.int_addsub.constraint_mode(1);
                2 : cov.int_mul.constraint_mode(1);
                3 : cov.fp_addsub.constraint_mode(1);
                4 : cov.fp_mul.constraint_mode(1);
                5 : cov.fp_maddsub.constraint_mode(1);
                6 : cov.fp_nmaddsub.constraint_mode(1);
                7 : cov.int_all.constraint_mode(1);
                8 : cov.s_all.constraint_mode(1);
                9 : cov.d_all.constraint_mode(1);
                10: cov.all.constraint_mode(1);       
            endcase

            repeat (TESTNUM) begin
                
                opgroup_i = $urandom_range(1);
                void'(cov.randomize());
                ctrl_i  = opgroup_i ? $urandom_range(3) : CtrlDecode(cov.ctrl);
                valid_i = 1;
                opa_i   = cov.op_a;
                opb_i   = cov.op_b;
                rm_i    = rm_t'(cov.rm);
                @(posedge valid_o);
                repeat ($urandom_range(1, 5)) @(negedge clk);
                ack_i   = 1;
                @(negedge clk);
                ack_i   = 0;
                repeat ($urandom_range(0, 1)) begin 
                    valid_i = 0;
                    @(negedge clk);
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

    bit isCorrect;
    int file;
    initial begin

        file = $fopen("test/tb_results/alu_top.txt");

        forever begin
            @(posedge (~clk && valid_o));
            // GET EXPECTED OUTPUT
            case (opgroup_i)
                0: begin
                    case (cov.ctrl) inside
                        0 : ref_result      = cov.intA + cov.intB;
                        1 : ref_result      = cov.intA - cov.intB;
                        2 : ref_result      = $signed(cov.intA) * $signed(cov.intB);
                        3 : begin
                            signed_prod     = $signed(cov.intA) * $signed(cov.intB);
                            ref_result      = signed_prod[63:32];
                        end
                        4 : begin
                            signed_a        = cov.intA[31] ? -$signed(cov.intA[31:0]) : (cov.intA[31:0]);
                            unsigned_prod   = signed_a * cov.intB;
                            signed_prod     = cov.intA[31] ? ~unsigned_prod + 1 : unsigned_prod;
                            ref_result      = signed_prod[63:32];
                        end
                        5 : begin
                            unsigned_prod   = cov.intA[31:0] * cov.intB[31:0];
                            ref_result      = unsigned_prod[63:32];
                        end
                        6 : ref_result      = $signed(cov.intA) < $signed(cov.intB);
                        7 : ref_result      = $unsigned(cov.intA) < $unsigned(cov.intB);
                        8 : ref_result      = $signed(cov.intA) >= $signed(cov.intB);
                        9 : ref_result      = $unsigned(cov.intA) >= $unsigned(cov.intB);
                        10: ref_result      = $signed(cov.intA) == $signed(cov.intB);
                        11: ref_result      = $signed(cov.intA) != $signed(cov.intB);
                        // [12:18] : begin
                        //     ref_result      = {ref_result32[31], 3'd0, ref_result32[30 -: 8], ref_result32[22:0], 29'd0};
                        //     ref_flags       = {ref_flags32.NV, ref_flags32.OF, ref_flags32.UF, ref_flags32.NX};
                        //     dut_out32       = {dut_out64[63], dut_out64[59 -: 8], dut_out64[51 -: 23]};
                        // end
                        // [19:25] : begin
                        //     ref_result      = ref_result64;
                        //     ref_flags       = {ref_flags64.NV, ref_flags64.OF, ref_flags64.UF, ref_flags64.NX};
                        // end
                    endcase
                end
                1: begin
                    ref_result = GetExpDivRem(ctrl_i, cov.op_a, cov.op_b);
                end
                default: ref_result = 0;
            endcase
                

            // Checks if the DUT output == Reference Model Output
            case (cov.ctrl) inside
                [ 0:11]: isCorrect = ref_result[31:0] == out_o[31:0];
                // [12:18]: isCorrect = (dut_out32 == ref_result32) && (dut_flags == ref_flags);
                // [19:25]: isCorrect = (dut_out64 == ref_result64) && (dut_flags == ref_flags);
            endcase

            assert (isCorrect) 
            else begin
                $fdisplay(file, "OpA   : %b", opa_i[31:0]);
                $fdisplay(file, "OpB   : %b", opb_i[31:0]);
                $fdisplay(file, "Ctrl  : %b", ctrl_i);
                $fdisplay(file, "DutOut: %b", out_o[31:0]);
                $fdisplay(file, "RefOut: %b\n", ref_result);
            end
            
        end
    end

    function int GetExpDivRem (input bit [2:0] ctrl_i, input int opa_i, input int opb_i);
        case (ctrl_i)
            0: begin
                if (opb_i == 0) begin
                    return -1;
                end
                else if (($signed(opa_i) == -2**31) && ($signed(opb_i) == -1)) begin
                    return opa_i;
                end
                else begin
                    return $signed(opa_i) / $signed(opb_i);
                end   
            end 
            1: begin
                if (opb_i == 0) begin
                    return opa_i;
                end
                else if (($signed(opa_i) == -2**31) && ($signed(opb_i) == -1)) begin
                    return 0;
                end
                else begin
                    return $signed(opa_i) % $signed(opb_i);
                end   
            end 
            2: begin
                if (opb_i == 0) begin
                    return 2**32 - 1;
                end
                else begin
                    return $unsigned(opa_i) / $unsigned(opb_i); 
                end   
            end 
            3: begin
                if (opb_i == 0) begin
                    return opa_i;
                end
                else begin
                    return $unsigned(opa_i) % $unsigned(opb_i); 
                end   
            end 

            default: return 0;
        endcase
        
    endfunction

    function bit [4:0] CtrlDecode (input bit [3:0] ctrl_i);
        case (ctrl_i)
                0 : return 5'b00_000;
                1 : return 5'b00_001;
                2 : return 5'b01_000;
                3 : return 5'b01_001;
                4 : return 5'b01_010;
                5 : return 5'b01_011;
                6 : return 5'b11_000;
                7 : return 5'b11_001;
                8 : return 5'b11_010;
                9 : return 5'b11_011;
                10: return 5'b11_100;
                11: return 5'b11_101;
                12: return 5'b00_100;
                13: return 5'b00_101;
                14: return 5'b01_100;
                15: return 5'b10_000;
                16: return 5'b10_001;
                17: return 5'b10_010;
                18: return 5'b10_011;
                19: return 5'b00_110;
                20: return 5'b00_111;
                21: return 5'b01_110;
                22: return 5'b10_100;
                23: return 5'b10_101;
                24: return 5'b10_110;
                25: return 5'b10_111;
                default: return 5'b00_000; 
        endcase
        
    endfunction

endmodule