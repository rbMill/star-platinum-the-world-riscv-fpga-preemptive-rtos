module csr_fs (
    input   logic           clock,
    input   logic           reset_n,
    input   logic   [1:0]   fs_in,
    input   logic           fs_write,
    input   logic           fs_set,
    input   logic           fs_clr,
    input   logic           set_dirty,
    output  logic   [1:0]   fs
);


    always_ff @( posedge clock ) begin : fs_update
        if (~reset_n)
            fs <= 2'b01;
        else if (set_dirty)
            fs <= 2'b11;
        else if (fs_write)
            fs <= fs_in;
        else if (fs_set)
            fs <= fs | fs_in;
        else if (fs_clr)
            fs <= fs & ~fs_in;
    end

    
endmodule