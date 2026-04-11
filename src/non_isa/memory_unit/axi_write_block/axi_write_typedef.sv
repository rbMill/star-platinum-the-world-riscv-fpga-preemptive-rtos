package axi_write_pkg;

    typedef enum logic [2:0] { WRITE_IDLE, WRITE_ADDR, WRITE_DATA, WRITE_RESP, WRITE_DONE } axi_write_master_state_t;
    
endpackage