/* SPDX-FileCopyrightText: 2026 HI-REST and the HFIM contributors */
/* SPDX-License-Identifier: MIT */

/*
 * sum_a - the program of the first standalone RTL check, unchanged inside
 * HFIM's window: the same loop and the same registers (a0 accumulator, t0
 * pointer, t1 loop bound, s11 never used). It stores the sum in `result`
 * and ends with fim_exit(0) instead of writing the check's MMIO words.
 */
    .text
    .globl main
main:
    call fim_init
    la   t0, array
    la   t1, array_end
    li   a0, 0
loop:
    lw   t2, 0(t0)
    add  a0, a0, t2
    addi t0, t0, 4
    bne  t0, t1, loop
    la   t3, result
    sw   a0, 0(t3)
    li   a0, 0
    call fim_exit

    .data
    .align 2
array:
    .word 3, 1, 4, 1, 5, 9, 2, 6, 5, 3, 5, 8, 9, 7, 9, 3
    .word 2, 3, 8, 4, 6, 2, 6, 4, 3, 3, 8, 3, 2, 7, 9, 5
array_end:

    .bss
    .align 2
    .globl result
    .type result, @object
    .size result, 4
result:
    .zero 4
