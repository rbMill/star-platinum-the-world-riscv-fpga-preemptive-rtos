package excpt_typedefs;

    typedef struct packed {
        logic misalign_jump;          // Misaligned Instruction Address
        logic instr_accfault;       // Instruction Access Fault
        logic misalign_load;        // Misaligned Load Address
        logic load_accfault;        // Load Access Fault
        logic misalign_store;       // Misaligned Store / AMO Address
        logic store_accfault;       // Store Access Fault
    } excpt_type_t;
        
endpackage