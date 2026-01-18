import sdram_ctrl_pkg::*;


module sdram_ctrl_comb #(
    parameter logic [2:0]   CAS_LATENCY,
    parameter logic [2:0]   RD_BURST_LENGTH
) (
    axi_if.s_inbound            bus,

    input   logic   [31:0]      sdram_dq,
    input   logic   [31:0]      addr_buffer,
    output  logic   [31:0]      next_addr_buffer,

    input   sdram_main_state_t  state,
    input   logic   [ 1:0]      substate,
    input   logic   [13:0]      count,
    input   logic   [ 9:0]      refresh_cntr,
    output  sdram_main_state_t  next_state,
    output  logic   [ 1:0]      next_substate,
    output  logic   [13:0]      next_count,
    output  logic   [ 9:0]      next_refresh_cntr,
    output  logic               next_drive_dq,
    output  logic   [31:0]      next_dq,
    output  logic   [ 3:0]      next_dqm,
    output  logic   [ 1:0]      next_ba,
    output  logic   [12:0]      next_addr,
    output  logic               next_we_n,
    output  logic               next_cas_n,
    output  logic               next_ras_n,
    output  logic               next_cs_n,
    output  logic               next_awready,
    output  logic               next_wready
);


    logic auto_refresh_required;


    always_comb begin : auto_refresh_required_update
        auto_refresh_required = refresh_cntr < 10'h10;
    end


    always_comb begin : addr_buffer_update
        if (bus.s_axi_awvalid & bus.s_axi_awready)
            next_addr_buffer = bus.s_axi_awaddr;
        else
            next_addr_buffer = addr_buffer;
    end


    always_comb begin : state_update
        case (state)

            MAIN_INIT   :   next_state = ((substate == INIT_DONE) & (count == 0)) ? MAIN_CONFIG : MAIN_INIT;
            MAIN_CONFIG :   next_state = ((substate == CONFIG_WAITE) & (count == 0)) ? MAIN_IDLE : MAIN_CONFIG;
            
            MAIN_IDLE   :   begin
                if (auto_refresh_required)
                    next_state = MAIN_AUTO;
                else if (bus.s_axi_awvalid)
                    next_state = MAIN_WRITE;
                else
                    next_state = MAIN_IDLE;
            end

            MAIN_WRITE  :   next_state = (bus.s_axi_bready & (substate == WRITE_RESP)) ? ((count == 0) ? MAIN_IDLE : MAIN_WAIT) : MAIN_WRITE;

            MAIN_AUTO   :   next_state = MAIN_WAIT;
            MAIN_WAIT   :   next_state = (count == 0) ? MAIN_IDLE : MAIN_WAIT;

            default: next_state = MAIN_INIT;

        endcase
    end


    always_comb begin : substate_update
        case (state)

            MAIN_INIT   :   case (substate)
                INIT_DELAY  :   next_substate = (count == 0) ? INIT_AUTO : INIT_DELAY;
                INIT_AUTO   :   next_substate = (count == 0) ? INIT_DONE : INIT_WAIT;
                INIT_WAIT   :   next_substate = auto_refresh_required ? INIT_AUTO : INIT_WAIT;
                INIT_DONE   :   next_substate = (count == 0) ? CONFIG_MODE : INIT_DONE;
                default: next_substate = 2'bX;
            endcase

            MAIN_CONFIG :   case (substate)
                CONFIG_MODE :   next_substate = CONFIG_WAITM;
                CONFIG_WAITM:   next_substate = (count == 0) ? CONFIG_EXT : CONFIG_WAITM;
                CONFIG_EXT  :   next_substate = CONFIG_WAITE;
                CONFIG_WAITE:   next_substate = (count == 0) ? 2'b00 : CONFIG_WAITE; 
                default: next_substate = 2'bX;
            endcase

            MAIN_IDLE   :   begin
                if (auto_refresh_required)
                    next_substate = 2'b0;
                else if (bus.s_axi_awvalid)
                    next_substate = WRITE_ROW;
                else
                    next_substate = 2'bX;
            end

            MAIN_WRITE  :   case (substate)
                WRITE_ROW   :   next_substate = WRITE_WAITR;
                WRITE_WAITR :   next_substate = (bus.s_axi_wvalid & (count == 0)) ? WRITE_DATA : WRITE_WAITR;
                WRITE_DATA  :   next_substate = WRITE_RESP;
                WRITE_RESP  :   next_substate = (bus.s_axi_bready) ? 2'bX : WRITE_RESP;
                default: next_substate = 2'bX;
            endcase

            default: next_substate = 2'bX;

        endcase
    end


    always_comb begin : count_update
        case (state)

            MAIN_INIT   : case (substate)
                INIT_DELAY  :   next_count = (count == 0) ? 14'h3FFF : count - 1'b1;
                INIT_AUTO   :   next_count = (count == 0) ? 14'h7 : count;
                INIT_WAIT   :   next_count = auto_refresh_required ? count - 1'b1 : count;
                INIT_DONE   :   next_count = (count == 0) ? 14'h0 : count - 1'b1;
                default: next_count = count;
            endcase

            MAIN_CONFIG : case (substate)
                CONFIG_MODE :   next_count = 14'h3;
                CONFIG_WAITM:   next_count = count - 1'b1;
                CONFIG_EXT  :   next_count = 14'h3;
                CONFIG_WAITE:   next_count = count - 1'b1;
                default: next_count = count;
            endcase

            MAIN_IDLE   : begin
                if (auto_refresh_required)
                    next_count = 14'h7;
                else
                    next_count = count; 
            end

            MAIN_WRITE  : case (substate)
                WRITE_ROW   :   next_count = 14'h4;
                WRITE_WAITR :   next_count = count - 1'b1;
                WRITE_DATA  :   next_count = 14'h4;
                WRITE_RESP  :   next_count = (count == 0) ? 14'b0 : count - 1'b1;
                default: next_count = count;
            endcase

            MAIN_AUTO   :   next_count = count;
            MAIN_WAIT   :   next_count = count - 1'b1;

            default: next_count = count;
        endcase
    end


    always_comb begin : refresh_cntr_update
        if ((state == MAIN_INIT) & (substate inside {INIT_DELAY, INIT_AUTO}))
            next_refresh_cntr = 10'd780;
        else if (state == MAIN_AUTO)
            next_refresh_cntr = 10'd780;
        else if (refresh_cntr != 0)
            next_refresh_cntr = refresh_cntr - 1'b1;
        else
            next_refresh_cntr = refresh_cntr;
    end


    // Subject to change
    always_comb begin : drive_dq_update
        next_drive_dq = (state == MAIN_WRITE) & (substate == WRITE_DATA);
    end


    always_comb begin : dq_update
        next_dq = bus.s_axi_wdata;
    end


    always_comb begin : dqm_update
        next_dqm = bus.s_axi_wstrb;
    end


    always_comb begin : ba_update
        case (state)

            MAIN_CONFIG : case (substate)
                CONFIG_MODE : next_ba = 2'b00;
                CONFIG_EXT  : next_ba = 2'b10;
                default: next_ba = 2'bX;
            endcase

            MAIN_WRITE  : case (substate)
                WRITE_ROW   : next_ba = bus.s_axi_awaddr[25:24];
                WRITE_DATA  : next_ba = addr_buffer[25:24]; 
                default: next_ba = 2'bX;
            endcase

            default: next_ba = 2'bX;

        endcase
    end


    always_comb begin : addr_update
        case (state)
            
            MAIN_CONFIG : case (substate)
                CONFIG_MODE : next_addr = {3'b0, 1'b1, 2'b0, CAS_LATENCY, 1'b0, RD_BURST_LENGTH};
                CONFIG_EXT  : next_addr = 13'b0;
                default: next_addr = 13'bX;
            endcase

            MAIN_WRITE  : case (substate)
                WRITE_ROW   : next_addr = bus.s_axi_awaddr[23:11];
                WRITE_DATA  : next_addr = {2'b0, 1'b1, addr_buffer[10:2]};
                default: next_addr = 13'bX;
            endcase

            default: next_addr = 13'bX;

        endcase
    end


    always_comb begin : we_n_update
        case (state)

            MAIN_INIT   : next_we_n = 1'b1;

            MAIN_CONFIG : case (substate)
                CONFIG_MODE : next_we_n = 1'b0;
                CONFIG_EXT  : next_we_n = 1'b0; 
                default: next_we_n = 1'b1;
            endcase

            MAIN_IDLE   : next_we_n = 1'b1;

            MAIN_WRITE  : case (substate)
                WRITE_DATA  : next_we_n = 1'b0;
                default: next_we_n = 1'b1;
            endcase

            MAIN_AUTO   : next_we_n = 1'b1;
            MAIN_WAIT   : next_we_n = 1'b1;

            default: next_we_n = 1'bX;

        endcase
    end


    always_comb begin : cas_n_update
        case (state)

            MAIN_INIT   : case (substate)
                INIT_AUTO   : next_cas_n = 1'b0; 
                default: next_cas_n = 1'b1;
            endcase

            MAIN_CONFIG : case (substate)
                CONFIG_MODE : next_cas_n = 1'b0;
                CONFIG_EXT  : next_cas_n = 1'b0; 
                default: next_cas_n = 1'b1;
            endcase

            MAIN_IDLE   : next_cas_n = 1'b1;

            MAIN_WRITE  : case (substate)
                WRITE_DATA  : next_cas_n = 1'b0;
                default: next_cas_n = 1'b1;
            endcase

            MAIN_AUTO   : next_cas_n = 1'b0;
            MAIN_WAIT   : next_cas_n = 1'b1;

            default: next_cas_n = 1'bX;

        endcase
    end


    always_comb begin : ras_n_update
        case (state)

            MAIN_INIT   : case (substate)
                INIT_AUTO   : next_ras_n = 1'b0;
                default: next_ras_n = 1'b1;
            endcase

            MAIN_CONFIG : case (substate)
                CONFIG_MODE : next_ras_n = 1'b0;
                CONFIG_EXT  : next_ras_n = 1'b0; 
                default: next_ras_n = 1'b1;
            endcase

            MAIN_IDLE   : next_ras_n = 1'b1;

            MAIN_WRITE  : case (substate)
                WRITE_ROW   : next_ras_n = 1'b0; 
                default: next_ras_n = 1'b1;
            endcase

            MAIN_AUTO   : next_ras_n = 1'b0;
            MAIN_WAIT   : next_ras_n = 1'b1;

            default: next_ras_n = 1'bX;

        endcase
    end


    always_comb begin : cs_n_update
        case (state)
        
            MAIN_INIT   : case (substate)
                INIT_AUTO   : next_cs_n = 1'b0;
                default: next_cs_n = 1'b1;
            endcase

            MAIN_CONFIG : case (substate)
                CONFIG_MODE : next_cs_n = 1'b0;
                CONFIG_EXT  : next_cs_n = 1'b0;
                default: next_cs_n = 1'b1;
            endcase

            MAIN_IDLE   : next_cs_n = 1'b1;

            MAIN_WRITE  : case (substate)
                WRITE_ROW   : next_cs_n = 1'b0;
                WRITE_DATA  : next_cs_n = 1'b0;
                default: next_cs_n = 1'b1;
            endcase

            MAIN_AUTO   : next_cs_n = 1'b0;
            MAIN_WAIT   : next_cs_n = 1'b1;

            default: next_cs_n = 1'bX;

        endcase
    end


    always_comb begin : awready_update
        next_awready = (state == MAIN_WRITE) & (substate == WRITE_ROW);
    end


    always_comb begin : wready_update
        next_wready = (state == MAIN_WRITE) & (substate == WRITE_DATA);
    end

    
endmodule