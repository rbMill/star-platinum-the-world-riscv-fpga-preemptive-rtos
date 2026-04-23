package write2file_pkg;

    class write2file;

        bit     isHeaderDone;
        int     file_arr    [0:5];
        int     mif_arr     [0:5];
        int     width_arr   [0:5];
        longint op_out_arr  [0:3];
        int     max_addr;

        int     txt;
        int     mif;

        function new (int txt, int mif, int max_addr);
            
            this.txt = txt;
            this.mif = mif;
            this.max_addr = max_addr;
            
        endfunction

        function void WriteAll (
            int       addr,
            longint   opa,
            longint   opb,
            longint   opc,
            longint   exp_out,
            bit [4:0] expflags,
            bit [4:0] ctrl, bit [1:0] opgroup, bit [2:0] rm, bit [2:0] drm,
            bit isEOF
        );
            
            if (~isHeaderDone) begin
                WriteHeader(txt, 280, 0);
                WriteHeader(mif, 280, 1);
                isHeaderDone = 1;
            end

            Write2File(addr, opa, opb, opc, exp_out, expflags, ctrl, opgroup, rm, drm);

            if (isEOF) begin
                WriteFooter(mif);
            end

        endfunction

        function void Write2File(
            int       addr,
            longint   opa,
            longint   opb,
            longint   opc,
            longint   exp_out,
            bit [4:0] expflags,
            bit [4:0] ctrl, bit [1:0] opgroup, bit [2:0] rm, bit [2:0] drm
        );
            
            $fdisplay(txt, "%4h_%2h_%16h_%16h_%16h_%16h   // Addr = %0d", {ctrl, opgroup, rm, drm}, expflags, exp_out
                                , opc, opb, opa, addr);
            $fdisplay(mif, "%5d : %4h%2h%16h%16h%16h%16h;", addr, {ctrl, opgroup, rm, drm}, expflags, exp_out
                                , opc, opb, opa);
            
        endfunction

        function void WriteHeader(int file, int width, bit isMIF);
            
            if (isMIF) begin                
                $fdisplay(file, "DEPTH = %0d;", max_addr);
                $fdisplay(file, "WIDTH = %0d;", width);
                $fdisplay(file, "ADDRESS_RADIX = DEC;");
                $fdisplay(file, "DATA_RADIX = HEX;");
                $fdisplay(file, "CONTENT");
                $fdisplay(file, "BEGIN      -- Format = Addr : 16'{3'd0, ctrl, opgroup, rm, drm}  8'{3'd0, exp_flags}  64'exp_out  64'opc  64'opb  64'opa");
            end  
            else begin
                $fdisplay(file, "// DEPTH = %0d;", max_addr);
                $fdisplay(file, "// WIDTH = %0d;", width);
                $fdisplay(file, "// ADDRESS_RADIX = DEC;");
                $fdisplay(file, "// DATA_RADIX = HEX;");
                $fdisplay(file, "// CONTENT");
                $fdisplay(file, "// BEGIN      -- Format = Addr : 16'{3'd0, ctrl, opgroup, rm, drm}  8'{3'd0, exp_flags}  64'exp_out  64'opc  64'opb  64'opa");
            end
            
        endfunction

        function void WriteFooter(int file);
            
            $fdisplay(file, "END;");
            
        endfunction

    endclass //write2file
    
endpackage