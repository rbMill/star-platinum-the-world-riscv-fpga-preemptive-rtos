package sdram_typedefs;

    typedef enum logic [3:0] {
        INIT_DELAY, INIT_PRECHARGE, INIT_AUTO, INIT_WAIT,
        CONFIG_MODE, SDRAM_IDLE, ACTIVE, READ_CMD,
        SDRAM_READ_DATA, WRITE, ACTIVE_WAIT,
        PRECHARGE, REFRESH
    } sdram_state_t;

endpackage