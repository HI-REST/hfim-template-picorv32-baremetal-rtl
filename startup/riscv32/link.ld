/* SPDX-FileCopyrightText: 2026 HI-REST and the HFIM contributors */
/* SPDX-License-Identifier: MIT */

/* hfim-rtl-picorv32: 128 KiB of RAM at 0x0, where PicoRV32 resets. The
 * stack grows down from the top of RAM; its 16 KiB reservation is
 * __stack_bottom to __stack_top (section: .stack, .stack-live). Every
 * section lies in RAM. */
OUTPUT_ARCH(riscv)
ENTRY(_start)
MEMORY { RAM (rwx) : ORIGIN = 0x00000000, LENGTH = 128K }
SECTIONS {
  .text : { KEEP(*(.text.start)) *(.text .text.*) } > RAM
  .rodata : { *(.rodata .rodata.* .srodata .srodata.*) } > RAM
  .data : { *(.data .data.* .sdata .sdata.*) } > RAM
  .bss (NOLOAD) : ALIGN(4) {
    __bss_start = .;
    *(.bss .bss.* .sbss .sbss.* COMMON)
    . = ALIGN(4);
    __bss_end = .;
  } > RAM
  __stack_top = ORIGIN(RAM) + LENGTH(RAM);
  __stack_bottom = __stack_top - 0x4000;
  /DISCARD/ : { *(.comment) *(.riscv.attributes) *(.note*) }
}
