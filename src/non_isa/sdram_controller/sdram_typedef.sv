package sdram_ctrl_pkg;

    // Substates
    typedef enum logic [2:0] { INIT_DELAY, INIT_AUTO, INIT_WAIT, INIT_DONE } sdram_init_state_t;
    typedef enum logic [2:0] { CONFIG_MODE, CONFIG_WAITM, CONFIG_EXT, CONFIG_WAITE } sdram_config_state_t;
    typedef enum logic [2:0] { WRITE_ROW, WRITE_WAITR, WRITE_DATA, WRITE_RESP } sdram_write_state_t;
    typedef enum logic [2:0] { READ_ROW, READ_CMD, READ_WAITC, READ_DATA, READ_RETURN } sdram_read_state_t;

    // Main state
    typedef enum logic [3:0] { MAIN_INIT, MAIN_CONFIG, MAIN_IDLE, MAIN_AUTO, MAIN_WAIT, MAIN_WRITE, MAIN_READ } sdram_main_state_t;

endpackage