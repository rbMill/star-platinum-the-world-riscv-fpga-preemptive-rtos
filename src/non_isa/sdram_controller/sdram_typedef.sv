package sdram_typedefs;

    typedef enum logic [3:0] {
        INIT_DELAY, INIT_PRECHARGE, INIT_AUTO, INIT_WAIT,
        CONFIG_MODE, IDLE, ACTIVE, READ_CMD,
        READ_DATA, WRITE_1, WRITE_2, ACTIVE_WAIT,
        PRECHARGE, REFRESH
    } sdram_state_t;

endpackage