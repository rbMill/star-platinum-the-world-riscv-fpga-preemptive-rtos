package fpga_typedef_pkg;

    typedef enum logic [1:0] { 
        MS0_INITIALIZE,
        MS1_DISPLAY_LINE1,
        MS2_DISPLAY_LINE2
    } main_state_t;

    typedef enum logic [2:0] { 
        IS0_INIT_RESET,
        IS1_FUNCSET1,
        IS2_FUNCSET2,
        IS3_FUNCSET3,
        IS4_DISPLAY_CONTROL,
        IS5_DISPLAY_CLEAR,
        IS6_ENTRY_MODE,
        IS7_INIT_DONE
    } init_state_t;

    typedef enum logic [3:0] { 
        CS0_WAIT_RESET,
        CS1_IDLE,
        CS2_STABILIZE_BUSY_COMMAND,
        CS3_ENH_BUSY_COMMAND,
        CS4_ENL_BUSY_COMMAND,
        CS5_IS_BUSY,
        CS6_STABILIZE_COMMAND_HNIBB,
        CS7_ENH_COMMAND_HNIBB,
        CS8_ENL_COMMAND_HNIBB,
        CS9_STABILIZE_COMMAND_LNIBB,
        CS10_ENH_COMMAND_LNIBB,
        CS11_ENL_COMMAND_LNIBB
    } command_state_t;

    typedef enum logic [4:0] { 
        DS_SET_ADDR,
        DS15,
        DS14,
        DS13,
        DS12,
        DS11,
        DS10,
        DS9,
        DS8,
        DS7,
        DS6,
        DS5,
        DS4,
        DS3,
        DS2,
        DS1,
        DS0
    } character_state_t;

    typedef struct packed {
        logic c;
        logic n;
        logic s;
        logic e;
        logic w;
    } btn_t;

    typedef struct packed {
        logic short_wait;
        logic long_wait;
        logic stabilize;
        logic reset;
        logic before_read_busy;
        logic high_enable;
        logic low_enable;
    } timer_flags_t;

    typedef enum logic [3:0] { 
        NO_COMMAND,
        CLEAR,
        RETURN_HOME,
        ENTRY_MODE,
        DISPLAY_CONTROL,
        CURSOR_AND_SHIFT,
        FUNCTION_SET,
        CGRAM_ADDRESS,
        DDRAM_ADDRESS,
        READ_BUSY_AND_ADDRESS,
        WRITE_DATA,
        READ_DATA
    } command_t;
    
    typedef enum logic [4:0] { 
        HEX_0, 
        HEX_1, 
        HEX_2, 
        HEX_3, 
        HEX_4, 
        HEX_5, 
        HEX_6, 
        HEX_7, 
        HEX_8, 
        HEX_9, 
        HEX_A, 
        HEX_B, 
        HEX_C, 
        HEX_D, 
        HEX_E, 
        HEX_F,
        CHAR_G,
        CHAR_I,
        CHAR_L,
        CHAR_M,
        CHAR_R,
        CHAR_S,
        CHAR_T,
        CHAR_U,
        CHAR_V,
        CHAR_BLANK,
        CHAR_COLON
    } char_t;


endpackage
