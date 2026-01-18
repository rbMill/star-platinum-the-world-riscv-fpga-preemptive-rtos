interface sdram_if;
    
    logic   [31:0]  sdram_dq;
    logic   [ 3:0]  sdram_dqm;

    logic   [12:0]  sdram_addr;
    logic   [ 1:0]  sdram_ba;

    logic           sdram_clk;
    logic           sdram_cke;

    logic           sdram_we_n;
    logic           sdram_cas_n;
    logic           sdram_ras_n;
    logic           sdram_cs_n;


    modport controller (
        output  sdram_dq,
        output  sdram_dqm,

        output  sdram_addr,
        output  sdram_ba,

        output  sdram_clk,
        output  sdram_cke,

        output  sdram_we_n,
        output  sdram_cas_n,
        output  sdram_ras_n,
        output  sdram_cs_n
    );
    

endinterface //sdram_if