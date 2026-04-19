import typedefs::*;
module dut_decoder (
    input   logic           clk,
    input   logic           rst_n,
    input   integer         ctrl_i,
    input   logic [2:0]     rm_i,
    input   logic [2:0]     drm_i,
    input   logic [63:0]    opa_i,
    input   logic [63:0]    opb_i,
    input   logic [63:0]    opc_i,
    output  logic [63:0]    dut_opa_o,
    output  logic [63:0]    dut_opb_o,
    output  logic [63:0]    dut_opc_o,
    output  logic [ 4:0]    dut_ctrl_o,
    output  rm_t            dut_rm_o,
    output  rm_t            dut_drm_o,
    output  logic [ 1:0]    dut_opgroup_o
);
    
    localparam bit [6:0] instr[70] = '{
        7'b00_00000,    //Int Add
        7'b00_00001,    //Int Sub
        7'b00_01000,    //Int Mul
        7'b00_01001,    //Int Mul High
        7'b00_01010,    //Int Mul High (S) (U)
        7'b00_01011,    //Int Mul High (U)
        7'b01_00000,    //Int Div
        7'b01_00001,    //Int Remainder
        7'b01_00010,    //Int Div (U)
        7'b01_00011,    //Int Remainder (U)
        7'b00_11000,    //LT
        7'b00_11001,    //LT (U)
        7'b00_11010,    //GT_EQ
        7'b00_11011,    //GT_EQ (U)
        7'b00_11100,    //EQ
        7'b00_11101,    //NEQ
        7'b10_00000,    //XOR
        7'b10_00001,    //OR
        7'b10_00010,    //AND
        7'b10_00011,    //Shift Left Logical
        7'b10_00100,    //Shift Right Logical
        7'b10_00101,    //Shift Right Arithmetic
        7'b11_00011,    //Move Int to F
        7'b11_11010,    //Int -> Single FP
        7'b11_11001,    //Int -> Double FP
        7'b11_11110,    //U_Int -> Single FP
        7'b11_11101,    //U_Int -> Double FP
        7'b00_10000,    //FMADD (Single)
        7'b00_10001,    //FMSUB (Single)
        7'b00_10010,    //FNMADD (Single)
        7'b00_10011,    //FNMSUB (Single)
        7'b00_00100,    //FP (Single) Add
        7'b00_00101,    //FP (Single) Sub
        7'b00_01100,    //FP (Single) Mul
        7'b01_00100,    //FP (Single) Div
        7'b01_00101,    //SQRT (Single)
        7'b11_00000,    //FP LT_EQ (Single)
        7'b11_00001,    //FP LT (Single)
        7'b11_00010,    //FP EQ (Single)
        7'b11_00101,    //FSGNJX (Single)
        7'b11_00110,    //FSGNJN (Single)
        7'b11_00111,    //FSGNJ (Single)
        7'b11_10100,    //FP Minimum (Single)
        7'b11_10110,    //FP Maximum (Single)
        7'b11_01011,    //Move F to Int
        7'b11_10000,    //Single -> Double Conv
        7'b11_10010,    //Classify (Single)
        7'b11_11000,    //Single FP -> Int
        7'b11_11100,    //Single FP -> U_Int
        7'b00_10100,    //FMADD (Double)
        7'b00_10101,    //FMSUB (Double)
        7'b00_10110,    //FNMADD (Double)
        7'b00_10111,    //FNMSUB (Double)
        7'b00_00110,    //FP (Double) Add
        7'b00_00111,    //FP (Double) Sub
        7'b00_01110,    //FP (Double) Mul
        7'b01_00110,    //FP (Double) Div
        7'b01_00111,    //SQRT (Double)
        7'b11_01000,    //FP LT_EQ (Double)
        7'b11_01001,    //FP LT (Double)
        7'b11_01010,    //FP EQ (Double)
        7'b11_01101,    //FSGNJX (Double)
        7'b11_01110,    //FSGNJN (Double)
        7'b11_01111,    //FSGNJ (Double)
        7'b11_10101,    //FP Minimum (Double)
        7'b11_10111,    //FP Maximum (Double)
        7'b11_10001,    //Double -> Single Conv
        7'b11_10011,    //Classify (Double)
        7'b11_11011,    //Double FP -> Int
        7'b11_11111     //Double FP -> U_Int
    };

    always_ff @( posedge clk ) begin
        if (!rst_n) begin
            dut_ctrl_o      <= 0;
            dut_opgroup_o   <= 0;
            dut_rm_o        <= RNE;
            dut_drm_o       <= RNE;
        end
        else begin
            dut_ctrl_o      <= instr[ctrl_i][4:0];
            dut_opgroup_o   <= instr[ctrl_i][6:5];
            dut_rm_o        <= rm_t'(rm_i);
            dut_drm_o       <= rm_t'(drm_i);
        end
    end

    always_ff @( posedge clk ) begin
        if (!rst_n) begin
            dut_opa_o       <= 0;
            dut_opb_o       <= 0;
            dut_opc_o       <= 0;
        end
        else begin
            dut_opa_o       <= opa_i;
            dut_opb_o       <= opb_i;
            dut_opc_o       <= opc_i;
        end
    end

    

endmodule
