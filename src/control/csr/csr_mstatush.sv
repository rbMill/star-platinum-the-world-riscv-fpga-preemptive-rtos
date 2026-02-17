module csr_mstatush (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,

    input   logic           mstatush_active,
    input   logic   [ 1:0]  mstatush_op,
    input   logic   [31:0]  mstatush_in,

    output  struct packed {
        logic   [20:0]  wpri0;
        logic           mdt;
        logic           mpelp;
        logic           wpri1;
        logic           mpv;
        logic           gva;
        logic           mbe;
        logic           sbe;
        logic   [ 3:0]  wpri2;
    } mstatush

);


    always_comb begin : mstatush_set
        // WPRI fieldsparam
        mstatush.wpri0 = 21'b0;
        mstatush.wpri1 =  1'b0;
        mstatush.wpri2 =  4'b0;

        // Double trap, not implemented
        mstatush.mdt = 1'b0;

        // Zicflip extension, not implement
        mstatush.mpelp = 1'b0;

        // Hypervisor field
        mstatush.mpv = 1'b0;
        mstatush.gva = 1'b0;

        // Privilege level endianness
        mstatush.mbe = 1'b0;
        mstatush.sbe = 1'b0;
    end

    
endmodule