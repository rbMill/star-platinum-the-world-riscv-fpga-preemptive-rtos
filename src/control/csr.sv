module csr #(
    parameter CORE_ID = 0
) (
    input   logic           clock,
    input   logic           reset_n,

    input   logic   [ 1:0]  machine_state,
    input   logic           ex_fp_store,

    input   logic   [11:0]  csr_addr,
    output  logic   [31:0]  csr_out
);

    // Machine-level CSR
    logic   [31:0]  misa;
    logic   [31:0]  mvendorid;
    logic   [31:0]  marchid;
    logic   [31:0]  mimpid;
    logic   [31:0]  mhartid;

    logic   [31:0]  mtvec;
    logic   [31:0]  mcause;
    logic   [31:0]  mie;
    logic   [31:0]  mip;
    logic   [31:0]  mscratch;
    logic   [31:0]  mepc;

    struct packed {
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
    } mstatus;

    struct packed {
        logic   [20:0]  wpri0;
        logic           mdt;
        logic           mpelp;
        logic           wpri1;
        logic           mpv;
        logic           gva;
        logic           mbe;
        logic           sbe;
        logic   [ 3:0]  wpri2;
    } mstatush;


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

        // Privilege level endianess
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
    end

    always_comb begin : mstatush_set
        // WPRI fields
        mstatush.wpri0 = 21'b0;
        mstatush.wpri1 =  1'b0;
        mstatush.wpri2 =  4'b0;

        // Zicflip extension, not implement
        mstatus.mpelp = 1'b0;

        // Privilege level endianness
        mstatus.mbe = 1'b0;
        mstatus.sbe = 1'b0;
    end


    logic   [1:0]   fs_in;
    logic   fs_write;
    logic   fs_set;
    logic   fs_clr;

    csr_fs  fs  (.*, .fs (mstatus.fs), .set_dirty (ex_fp_store));


endmodule