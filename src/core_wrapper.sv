`include "include/define.vh"


module core_wrapper #(
    parameter AXI_ID = 0
) (
    `RD_MASTER_AXI_IN_IF(0),
    `RD_MASTER_AXI_OUT_IF(0),
    `WR_MASTER_AXI_IN_IF(0),
    `WR_MASTER_AXI_OUT_IF(0),
    `RD_MASTER_AXI_IN_IF(1),
    `RD_MASTER_AXI_OUT_IF(1),
    `WR_MASTER_AXI_IN_IF(1),
    `WR_MASTER_AXI_OUT_IF(1),

    input   logic   clock,
    input   logic   reset_n,

    input   logic   [63:0]  mtime,

    input   logic           soft_intr,
    input   logic           timer_intr,

    input   logic           irq_uart
);

    axi_if  bus0 (clock, reset_n);
    axi_if  bus1 (clock, reset_n);

    riscv_core  #(AXI_ID) core (.*);

    `BUS_ASSIGN(0)
    `BUS_ASSIGN(1)

    
endmodule