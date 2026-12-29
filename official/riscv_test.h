// Lets the official RISC-V tests run on this processor.
// The normal version uses system instructions (CSRs, ecall) that it does not have.
#ifndef _ENV_SIMPLE_H
#define _ENV_SIMPLE_H

#define RVTEST_RV32U
#define RVTEST_RV64U
#define TESTNUM gp

#define RVTEST_CODE_BEGIN  \
        .section .text.init; \
        .globl _start;     \
_start: li TESTNUM, 0;
#define RVTEST_CODE_END

// the result goes in a0: 1 means passed, anything else is the failed case number x 2
#define RVTEST_PASS  li a0, 1;            88: jal x0, 88b;
#define RVTEST_FAIL  slli a0, TESTNUM, 1; 89: jal x0, 89b;

#define EXTRA_DATA
#define RVTEST_DATA_BEGIN  .align 4;
#define RVTEST_DATA_END

#endif
