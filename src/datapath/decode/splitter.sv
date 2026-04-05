module splitter (
    input   logic   [31:0]  id_instr,
    output  logic   [ 6:0]  opcode,
    output  logic   [ 4:0]  rs2,
    output  logic   [ 1:0]  funct2,
    output  logic   [ 2:0]  funct3,
    output  logic   [ 4:0]  funct5,
    output  logic   [ 6:0]  funct7,
    output  logic   [ 3:0]  fence_pred,
    output  logic   [ 3:0]  fence_succ,
    output  logic   [11:0]  id_csr_addr,
    output  logic   [11:0]  system_imm,
    output  logic   [ 1:0]  fmt,
    output  logic   [ 4:0]  id_return_addr,
    output  logic   [ 4:0]  id_read_addr1,
    output  logic   [ 4:0]  id_read_addr2,
    output  logic   [ 4:0]  id_read_addr3,
    output  logic   [ 2:0]  id_rm
);


    always_comb begin : disect_instr
        opcode = id_instr[6:0];
        fmt = id_instr[26:25];
        rs2 = id_instr[24:20];

        funct2 = id_instr[26:25];
        funct3 = id_instr[14:12];
        funct5 = id_instr[31:27];
        funct7 = id_instr[31:25];

        fence_pred = id_instr[27:24];
        fence_succ = id_instr[23:20];

        id_csr_addr = id_instr[31:20];

        system_imm  = id_instr[31:20];

        id_return_addr = id_instr[11:7];

        id_read_addr1 = id_instr[19:15];
        id_read_addr2 = id_instr[24:20];
        id_read_addr3 = id_instr[31:27];

        id_rm = id_instr[14:12];
    end


endmodule