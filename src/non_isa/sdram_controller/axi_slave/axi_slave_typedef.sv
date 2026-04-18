package axi_slave_pkg;

    typedef enum logic [3:0] {  IDLE, READ_ADDR, READ_DATA, 
                                WRITE_ADDR = 4'b1000, WRITE_DATA, WRITE_RESP } axi_slave_state_t;
    
endpackage