package axi_write_pkg;

    typedef enum logic [2:0] { IDLE, WRITE_ADDRESS, WRITE_DATA, WRITE_RESP } axi_write_state_t;
    
endpackage