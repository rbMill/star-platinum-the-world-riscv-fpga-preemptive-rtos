module csr_mstatus (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,

    input   logic   [ 1:0]  machine_state,
    input   logic           ex_fp_mode,
    output  logic           fp_disabled,

    input   logic           mret_trig,
    input   logic           trap_trig,
    output  logic           global_enable,

    input   logic           mstatus_active,
    input   logic   [ 1:0]  mstatus_op,
    input   logic   [31:0]  mstatus_in,

    output  logic   [ 1:0]  mpp_csr,

    output  struct packed   {
        logic           sd;
        logic   [5:0]   wpri0;
        logic           sdt;
        logic           spelp;
        logic           tsr;
        logic           tw;
        logic           tvm;
        logic           mxr;
        logic           sum;
        logic           mprv;
        logic   [1:0]   xs;
        logic   [1:0]   fs;
        logic   [1:0]   mpp;
        logic   [1:0]   vs;
        logic           spp;
        logic           mpie;
        logic           ube;
        logic           spie;
        logic           wpri1;
        logic           mie;
        logic           wpri2;
        logic           sie;
        logic           wpri3;
    } mstatus
);


    always_comb begin : mstatus_set
        // WPRI fields
        mstatus.wpri0 = 6'b0;
        mstatus.wpri1 = 1'b0;
        mstatus.wpri2 = 1'b0;
        mstatus.wpri3 = 1'b0;

        // Zicflip extension, not implemented
        mstatus.spelp = 1'b0;

        // Memory privilege, requires S-mode
        mstatus.mprv = 1'b0;
        mstatus.sum = 1'b0;

        // Privilege level endianess, fixed little endian
        mstatus.ube = 1'b0;

        // Trap on virtual memory access, requires S-mode
        mstatus.tvm = 1'b0;

        // Timeout wait, requires lower privilege levels
        mstatus.tw = 1'b0;

        // Trap SRET, requires S-mode
        mstatus.tsr = 1'b0;

        // Vector Extension state, not implemented
        mstatus.vs = 2'b0;

        // User-mode Extension state, not implemented
        mstatus.xs = 2'b0;

        // SD field, any status field is dirty = 1
        mstatus.sd = &mstatus.fs;

        // S-mode trap fields
        mstatus.sdt  = 1'b0;
        mstatus.spp  = 1'b0;
        mstatus.spie = 1'b0;
        mstatus.sie  = 1'b0;
        mstatus.mxr  = 1'b0;
    end

    always_comb begin : global_enable_set
        global_enable = mstatus.mie;
    end


    csr_mstatus_fs  fs  (
        .*,
        .fs         (mstatus.fs),
        .set_dirty  (ex_fp_mode),
        .fs_active  (mstatus_active),
        .fs_in      (mstatus_in[14:13]),
        .fs_op      (mstatus_op)
    );

    csr_mstatus_mpp mpp (
        .*,
        .mpp        (mstatus.mpp),
        .mpp_active (mstatus_active),
        .mpp_in     (mstatus_in[12:11]),
        .mpp_op     (mstatus_op)
    );

    csr_mstatus_mie mie (
        .*,
        .mpie       (mstatus.mpie),
        .mie        (mstatus.mie),
        .mie_active (mstatus_active),
        .mie_in     (mstatus_in[3]),
        .mie_op     (mstatus_op)
    );

    csr_mstatus_mpie mpie (
        .*,
        .mpie       (mstatus.mpie),
        .mie        (mstatus.mie),
        .mpie_active(mstatus_active),
        .mpie_in    (mstatus_in[7]),
        .mpie_op    (mstatus_op)
    );


endmodule