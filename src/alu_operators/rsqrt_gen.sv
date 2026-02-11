module rsqrt_gen;
    
    localparam DWIDTH = 8;

    int file = $fopen("./src/alu_operators/rsqrt_lut.txt");
    int file1 = $fopen("./src/alu_operators/recip_lut.txt");

    real rsqrt;
    bit [63:0] rsqrt_bin;
    real recip;
    bit [63:0] recip_bin;

    int max_int;
    real max_real;
    initial begin

        for (real i = 1.0; i < 4.0 ; i += ((3.0) / 2**DWIDTH)) begin
            rsqrt = 1/$sqrt(i);
            rsqrt_bin = $realtobits(rsqrt);
            $fdisplay(file, "%b %d", rsqrt_bin, rsqrt_bin[62:52]);
        end
        $fclose(file);

        max_int     = {(DWIDTH){1'b1}};
        max_real    = max_int * (1/(2**(DWIDTH-1)));
        for (real i = 1.0; i < 2.0 ; i += (1.0 / 2**DWIDTH)) begin
            recip = 1/i;
            recip_bin = $realtobits(recip);
            $fdisplay(file1, "%b %d", recip_bin, recip_bin[62:52]);
        end
        // $display("%d %g %g", max_int, max_real, (1/(2**(DWIDTH-1))));
        $fclose(file1);

        $finish;
    end

endmodule