package params;

    localparam INT_OPA_CAT = 22 + 1;            // + 1 is for inputs that do not fall into any category; For debugging purposes
    localparam INT_OPB_CAT = 22 + 1;

    localparam FP32_EXPA_CAT = 7 + 1;
    localparam FP32_EXPB_CAT = 7 + 1;
    localparam FP32_EXPC_CAT = 7 + 1;
    localparam FP32_MANTA_CAT = 6 + 1;
    localparam FP32_MANTB_CAT = 6 + 1;
    localparam FP32_MANTC_CAT = 6 + 1;

    localparam FP32_OPA_CAT = (FP32_EXPA_CAT - 1) * (FP32_MANTA_CAT - 1) + 1;
    localparam FP32_OPB_CAT = (FP32_EXPB_CAT - 1) * (FP32_MANTB_CAT - 1) + 1;
    localparam FP32_OPC_CAT = (FP32_EXPC_CAT - 1) * (FP32_MANTC_CAT - 1) + 1;

    localparam FP64_EXPA_CAT = 7 + 1;
    localparam FP64_EXPB_CAT = 7 + 1;
    localparam FP64_EXPC_CAT = 7 + 1;
    localparam FP64_MANTA_CAT = 6 + 1;
    localparam FP64_MANTB_CAT = 6 + 1;
    localparam FP64_MANTC_CAT = 6 + 1;

    localparam FP64_OPA_CAT = (FP64_EXPA_CAT - 1) * (FP64_MANTA_CAT - 1) + 1;
    localparam FP64_OPB_CAT = (FP64_EXPB_CAT - 1) * (FP64_MANTB_CAT - 1) + 1;
    localparam FP64_OPC_CAT = (FP64_EXPC_CAT - 1) * (FP64_MANTC_CAT - 1) + 1;

    localparam RM_MODE = 5;

    localparam int int_cov_start[INT_OPA_CAT] = '{
        32'h00_00_00_00,
        32'h00_00_00_01,
        32'hFF_FF_FF_FF,
        32'h80_00_00_00,
        32'h7F_FF_FF_FF,
        32'h00_00_00_01,
        32'h00_00_00_10,
        32'h00_00_01_00,
        32'h00_00_10_00,
        32'h00_01_00_00,
        32'h00_10_00_00,
        32'h01_00_00_00,
        32'h10_00_00_00,
        32'h70_00_00_00,
        32'h80_00_00_01,
        32'h80_00_00_10,
        32'h80_00_01_00,
        32'h80_00_10_00,
        32'h80_01_00_00,
        32'h80_10_00_00,
        32'h81_00_00_00,
        32'h90_00_00_00,
        32'h00_00_00_00             // For 0 to FFFF_FFFF range
    };

    localparam int int_cov_end[INT_OPA_CAT] = '{
        32'h00_00_00_00,
        32'h00_00_00_01,
        32'hFF_FF_FF_FF,
        32'h80_00_00_00,
        32'h7F_FF_FF_FF,
        32'h00_00_00_0F,
        32'h00_00_00_FF,
        32'h00_00_0F_FF,
        32'h00_00_FF_FF,
        32'h00_0F_FF_FF,
        32'h00_FF_FF_FF,
        32'h0F_FF_FF_FF,
        32'h1F_FF_FF_FF,
        32'h7F_FF_FF_FF,
        32'h80_00_00_0F,
        32'h80_00_00_FF,
        32'h80_00_0F_FF,
        32'h80_00_FF_FF,
        32'h80_0F_FF_FF,
        32'h80_FF_FF_FF,
        32'h8F_FF_FF_FF,
        32'hFF_FF_FF_FF,
        32'hFF_FF_FF_FF             // For 0 to FFFF_FFFF range
    };
    
    localparam bit [10:0] fp64_cov_exp_start[FP64_EXPA_CAT] = '{
        11'b0_00_00_00_00_00,
        11'b0_00_00_00_00_01,
        11'b0_11_11_11_11_11,
        11'b1_11_11_11_11_11,
        11'b0_00_00_00_00_10,
        11'b0_00_01_00_00_00,
        11'b1_00_01_11_11_11,
        11'b0_00_00_00_00_00        // For 0 to 11'b111_1111_1111 range
    };

    localparam bit [10:0] fp64_cov_exp_end[FP64_EXPA_CAT] = '{
        11'b0_00_00_00_00_00,
        11'b0_00_00_00_00_01,
        11'b0_11_11_11_11_11,
        11'b1_11_11_11_11_11,
        11'b0_00_00_11_11_11,
        11'b1_00_01_11_11_11,
        11'b1_11_11_11_11_10,
        11'b1_11_11_11_11_11        // For 0 to 11'b111_1111_1111 range
    };

    localparam bit [51:0] fp64_cov_mant_start[FP64_MANTA_CAT] = '{
        52'h0_000_000_000_000,
        52'hF_FFF_FFF_FFF_FFF,
        52'h0_000_000_000_001,
        52'h0_000_000_001_000,
        52'h8_000_000_000_000,
        52'hF_FFF_FFF_FFF_001,
        52'h0_000_000_000_000       // For 0 to 52'hF_FFF_FFF_FFF_FFF range
    };

    localparam bit [51:0] fp64_cov_mant_end[FP64_MANTA_CAT] = '{
        52'h0_000_000_000_000,
        52'hF_FFF_FFF_FFF_FFF,
        52'h0_000_000_000_FFF,
        52'h7_FFF_FFF_FFF_FFF,
        52'hF_FFF_FFF_FFF_000,
        52'hF_FFF_FFF_FFF_FFF,
        52'hF_FFF_FFF_FFF_FFF       // For 0 to 52'hF_FFF_FFF_FFF_FFF range
    };

    localparam bit [7:0] fp32_cov_exp_start[FP32_EXPA_CAT] = '{
        8'b00_00_00_00,
        8'b00_00_00_01,
        8'b01_11_11_11,
        8'b11_11_11_11,
        8'b00_00_00_10,
        8'b00_01_00_00,
        8'b10_00_00_00,
        8'b00_00_00_00              // For 0 to 8'b1111_1111 range
    };

    localparam bit [7:0] fp32_cov_exp_end[FP32_EXPA_CAT] = '{
        8'b00_00_00_00,
        8'b00_00_00_01,
        8'b01_11_11_11,
        8'b11_11_11_11,
        8'b00_00_11_11,
        8'b01_11_11_11,
        8'b11_11_11_10,
        8'b11_11_11_11              // For 0 to 8'b1111_1111 range
    };

    localparam bit [22:0] fp32_cov_mant_start[FP32_MANTA_CAT] = '{
        23'h000_000,
        23'h7FF_FFF,
        23'h000_001,
        23'h000_100,
        23'h400_000,
        23'h7FF_001,
        23'h000_000                 // For 0 to 23'h7FF_FFF range
    };

    localparam bit [22:0] fp32_cov_mant_end[FP32_MANTA_CAT] = '{
        23'h000_000,
        23'h7FF_FFF,
        23'h000_00F,
        23'h3FF_FFF,
        23'h7FF_000,
        23'h7FF_FFF,
        23'h7FF_FFF                 // For 0 to 23'h7FF_FFF range
    };

    localparam real int_covpoint_end[INT_OPA_CAT] = {
        0.03,
        0.06,
        0.09,
        0.12,
        0.15,
        0.18,
        0.22,
        0.26,
        0.3,
        0.35,
        0.4,
        0.46,
        0.53,
        0.6,
        0.63,
        0.67,
        0.71,
        0.75,
        0.8,
        0.86,
        0.93,
        1.0,
        1.0
    };

endpackage