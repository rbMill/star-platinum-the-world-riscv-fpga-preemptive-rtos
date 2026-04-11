package axi_read_pkg;
    
    typedef enum logic [1:0] { READ_IDLE, READ_ADDR, READ_DATA, READ_DONE } axi_read_master_state_t;

endpackage