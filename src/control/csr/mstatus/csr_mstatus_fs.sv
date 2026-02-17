module csr_mstatus_fs (
    input   logic           clock,
    input   logic           reset_n,
    input   logic           mm_stall,
    input   logic           set_dirty,
    input   logic           fs_active,
    input   logic   [1:0]   fs_in,
    input   logic   [1:0]   fs_op,
    output  logic   [1:0]   fs,
    output  logic           fp_disabled
);


    always_comb begin : disabled_set
        fp_disabled = ~|fs;
    end


    always_ff @( posedge clock ) begin : fs_update
        if (~reset_n)
            fs <= 2'b01;
        else if (mm_stall)
            fs <= fs;
        else if (set_dirty)
            fs <= 2'b11;
        else if (fs_active)
            case (fs_op)
                2'b01  : fs <=  fs_in;
                2'b10  : fs <=  fs_in | fs;
                2'b11  : fs <= ~fs_in & fs; 
                default: fs <=  fs;
            endcase
    end

    
endmodule