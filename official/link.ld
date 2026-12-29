ENTRY(_start)
SECTIONS
{
  . = 0x0000;                          /* instruction memory */
  .text : { *(.text.init) *(.text) *(.text.*) }
  . = 0x2000;                          /* data memory */
  .data : { *(.data) *(.data.*) *(.sdata) *(.rodata) *(.bss) }
}
