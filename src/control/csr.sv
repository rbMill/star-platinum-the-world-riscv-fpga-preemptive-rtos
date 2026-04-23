module csr #(
    parameter CORE_ID = 0
) (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           wb_valid,

    input   logic   [ 1:0]  machine_state,

    input   logic   [63:0]  mtime,

    input   logic           ex_fp_mode,
    input   logic   [ 4:0]  flags_in,
    output  logic           fp_disabled,

    output  logic   [ 2:0]  rm_csr,
    output  logic   [31:0]  mie_csr,
    output  logic   [31:0]  mip_csr,

    input   logic           trap_trig,
    input   logic   [31:0]  trap_number,
    input   logic   [31:0]  trap_pc,
    input   logic   [31:0]  trap_value,
    output  logic           global_enable,
    input   logic           mret_trig,

    output  logic   [31:0]  mtvec_csr,
    output  logic           mode_vector,

    output  logic   [31:0]  mepc_csr,
    output  logic   [ 1:0]  mpp_csr,

    input   logic           csr_active,
    input   logic   [ 1:0]  csr_op,
    input   logic   [31:0]  csr_in,
    input   logic   [11:0]  csr_addr,
    output  logic   [31:0]  csr_out,
    output  logic           invalid_csr_write
);

    // Floating-Point CSR
    logic   [31:0]  fflags;
    logic   [31:0]  frm;
    logic   [31:0]  fcsr;


    // Machine-level CSR
    logic   [31:0]  mvendorid;
    logic   [31:0]  marchid;
    logic   [31:0]  mimpid;
    logic   [31:0]  mhartid;

    logic   [31:0]  mstatus;
    logic   [31:0]  misa;
    // logic   [31:0]  medeleg;
    // logic   [31:0]  mideleg;
    logic   [31:0]  mie;
    logic   [31:0]  mtvec;
    logic   [31:0]  mstatush;
    // logic   [31:0]  medelegh;

    logic   [31:0]  mscratch;
    logic   [31:0]  mepc;
    logic   [31:0]  mcause;
    logic   [31:0]  mip;
    logic   [31:0]  mtval;


    always_comb begin : misa_set
        misa[31:30] = 2'b01;    // Indicate 32-bit CSR
        misa[29:26] = 4'b0;     // Default padding
        misa[25: 0] = 26'b00_0000_0000_0001_0001_0000_0000; // Implemented I, M
    end

    always_comb begin : mvendorid_set
        mvendorid = 32'b0;
    end

    always_comb begin : marchid_set
        marchid = 32'b0;
    end

    always_comb begin : mimpid_set
        mimpid = 32'b0;
    end

    always_comb begin : mhartid_set
        mhartid = CORE_ID;
    end


    logic   fflags_active;
    logic   frm_active;
    logic   fcsr_active;

    logic   mtvec_active;
    logic   mcause_active;
    logic   mstatus_active;
    logic   mstatush_active;
    logic   mscratch_active;
    logic   mepc_active;
    logic   mie_active;
    logic   mip_active;
    logic   mtval_active;


    csr_decoder decoder (.*);


    csr_fcsr float_csr (
        .*,
        .rm         (rm_csr),
        .fcsr_in    (csr_in),
        .fcsr_op    (csr_op)
    );

    csr_mtvec trap_vector (
        .*,
        .mtvec_in   (csr_in),
        .mtvec_op   (csr_op)
    );

    csr_mcause cause (
        .*,
        .mcause_in      (csr_in),
        .mcause_op      (csr_op)
    );

    csr_mstatus status (
        .*,
        .mstatus_in (csr_in),
        .mstatus_op (csr_op)
    );

    csr_mstatush statush (
        .*,
        .mstatush_in(csr_in),
        .mstatush_op(csr_op)
    );

    csr_mepc prev_pc (
        .*,
        .mepc_in    (csr_in),
        .mepc_op    (csr_op)
    );

    csr_mie int_enable (
        .*,
        .mie_in     (csr_in),
        .mie_op     (csr_op)
    );

    csr_mip int_pending (
        .*,
        .mip_in     (csr_in),
        .mip_op     (csr_op)
    );

    csr_mscratch scratch (
        .*,
        .mscratch_in(csr_in),
        .mscratch_op(csr_op)
    );


    csr_mtval trap_val (
        .*,
        .mtval_in   (csr_in),
        .mtval_op   (csr_op)
    );


    always_comb begin : invalid_csr_write_update
        invalid_csr_write = (&csr_addr[11:10]) & (|csr_op) & (machine_state < csr_addr[9:8]) & !(csr_addr inside {[12'h01:12'h03], [12'hF11:12'hF14], 12'h300, 12'h301, 12'h304, 12'h305, 12'h310, [12'h340:12'h344]});
    end


    always_ff @( posedge clock ) begin : csr_out_update
        if (~reset_n)
            csr_out <= 32'b0;
        else if (mm_stall)
            csr_out <= csr_out;
        else if (|csr_op & (machine_state >= csr_addr[9:8]))
            case (csr_addr)
                12'h001: csr_out <= fflags;
                12'h002: csr_out <= frm;
                12'h003: csr_out <= fcsr;

                12'hF11: csr_out <= mvendorid;
                12'hF12: csr_out <= marchid;
                12'hF13: csr_out <= mimpid;
                12'hF14: csr_out <= mhartid;

                12'h300: csr_out <= mstatus;
                12'h301: csr_out <= misa;
                // 12'h302: csr_out <= medeleg;
                // 12'h303: csr_out <= mideleg;
                12'h304: csr_out <= mie;
                12'h305: csr_out <= mtvec;
                12'h310: csr_out <= mstatush;
                // 12'h312: csr_out <= medelegh;

                12'h340: csr_out <= mscratch;
                12'h341: csr_out <= mepc;
                12'h342: csr_out <= mcause;
                12'h343: csr_out <= mtval;
                12'h344: csr_out <= mip;

                default: csr_out <= 32'b0;
            endcase
        else
            csr_out <= 32'b0;
    end

    `ifdef ZICNTR_ENABLE
    logic  [31:0]  rdcycle_h, rdcycle;
    logic  [31:0]  rdtime_h, rdtime;
    logic  [31:0]  rdinstret_h, rdinstret;
    
    zicntr counter (
        .clock      (clock),
        .wb_valid   (wb_valid),
        .reset_n    (reset_n),
        .rdcycle_h  (rdcycle_h),
        .rdtime_h   (rdtime_h),
        .rdinstret_h(rdinstret_h),
        .rdcycle    (rdcycle),
        .rdtime     (rdtime),
        .rdinstret  (rdinstret)
    );
    `endif

endmodule