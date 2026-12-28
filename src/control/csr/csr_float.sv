module csr_fcsr (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    
    input   logic           ex_fp_mode,
    input   logic   [ 4:0]  flags_in,
    output  logic   [ 2:0]  rm,

    input   logic           fcsr_active,
    input   logic           fflags_active,
    input   logic           frm_active,
    input   logic   [31:0]  fcsr_in,
    input   logic   [ 1:0]  fcsr_op,
    output  logic   [31:0]  fcsr,
    output  logic   [31:0]  fflags,
    output  logic   [31:0]  frm
);

    logic   [4:0]   flags;

    always_comb begin : reserved_set
        fcsr    = {24'b0, rm, flags};
        frm     = {29'b0, rm};
        fflags  = {27'b0, flags};
    end


    always_ff @( posedge clock ) begin : flags_update
        if (~reset_n)
            flags <= 5'b0;
        else if (mm_stall)
            flags <= flags;
        else if (ex_fp_mode)
            flags <= flags | flags_in;     // flags add up until software clears them
        else if (fcsr_active | fflags_active)
            case (fcsr_op)
                2'b01  : flags <=  fcsr_in[4:0];
                2'b10  : flags <=  fcsr_in[4:0] | flags;
                2'b11  : flags <= ~fcsr_in[4:0] & flags; 
                default: flags <=  flags;
            endcase
    end


    always_ff @( posedge clock ) begin : rm_update
        if (~reset_n)
            rm <= 3'b0;
        else if (mm_stall)
            rm <= rm;
        else if (fcsr_active)
            case (fcsr_op)
                2'b01  : rm <=  fcsr_in[7:5];
                2'b10  : rm <=  fcsr_in[7:5] | rm;
                2'b11  : rm <= ~fcsr_in[7:5] & rm;
                default: rm <=  rm;
            endcase
        else if (frm_active)
            case (fcsr_op)
                2'b01  : rm <=  fcsr_in[2:0];
                2'b10  : rm <=  fcsr_in[2:0] | rm;
                2'b11  : rm <= ~fcsr_in[2:0] & rm;
                default: rm <=  rm;
            endcase
    end

    
endmodule