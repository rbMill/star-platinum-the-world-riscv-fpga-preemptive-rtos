#ifndef _COMPLIANCE_MODEL_H
#define _COMPLIANCE_MODEL_H

#define RVMODEL_DATA_BEGIN                      \
    .align 4;                                   \
    .global begin_signature; begin_signature:

#define RVMODEL_DATA_END                        \
    .align 4;                                   \
    .global end_signature; end_signature:

#define RVMODEL_HALT                            \
    li x2, 0xFFFFFFFF;                          \
    li x1, 1;                                   \
    halt_cmd:                                   \
        sb x1, 0(x2);                           \
        j halt_cmd;                 
    

#define RVMODEL_BOOT

#define RVMODEL_IO_INIT
#define RVMODEL_IO_WRITE_STR(_R, _STR)
//RVTEST_IO_CHECK
#define RVMODEL_IO_CHECK()
//RVTEST_IO_ASSERT_GPR_EQ
#define RVMODEL_IO_ASSERT_GPR_EQ(_S, _R, _I)
//RVTEST_IO_ASSERT_SFPR_EQ
#define RVMODEL_IO_ASSERT_SFPR_EQ(_F, _R, _I)
//RVTEST_IO_ASSERT_DFPR_EQ
#define RVMODEL_IO_ASSERT_DFPR_EQ(_D, _R, _I)

#endif