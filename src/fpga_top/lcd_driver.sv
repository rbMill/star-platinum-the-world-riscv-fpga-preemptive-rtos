module lcd_driver (
    input   logic             clk,
    input   logic             rst_n,
    input   logic             print_str,
    input   logic [32*8-1:0]  str,
    output  logic             lcd_rw,
    output  logic             lcd_rs,
    output  logic             lcd_en,
    inout   wire  [     7:0]  lcd_data
);
    localparam STR_LEN = 33;

    logic print_char;
    logic [7:0] char2print;
    logic printer_busy;

    integer i;

    lcd_printer printer (
                        .clk(clk),
                        .lcd_we(lcd_rw),
                        .lcd_d_c(lcd_rs),
                        .lcd_cs(lcd_en),
                        .lcd_data(lcd_data),
                        .lcd_init(!rst_n),
                        .char(char2print),
                        .print(print_char),
                        .busy(printer_busy)
                        );

    always_ff @( posedge clk or negedge rst_n ) begin
        if (!rst_n) begin
            i <= 0;
            print_char <= 1'b0;
            char2print <= " ";
        end
        else if (print_str) begin

            if (!printer_busy && i < STR_LEN) begin
                print_char <= 1'b1;
                char2print <= str[(STR_LEN-i)*8 - 1 -: 8];
                i <= i + 1;
            end
            else begin
                print_char <= 1'b0;
            end

        end
        else begin
            i <= 0;
            print_char <= 1'b0;
        end
    end

endmodule