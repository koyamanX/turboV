OUTPUT_ARCH( "riscv" )
ENTRY(_start)

SECTIONS
{
  . = 0x80000000;
  .text.init : { *(.text.init) }
  .text : { *(.text .text.*) }
  . = ALIGN(0x4);
  .rodata : { *(.rodata .rodata.*) }
  . = (. <= 0x80001004) ? 0x80002000 : ALIGN(0x8);
  .sdata : { *(.sdata .sdata.*) }
  .data : { *(.data .data.*) }
  . = ALIGN(0x8);
  _tls_base = .;
  .tdata : { *(.tdata .tdata.*) }
  . = ALIGN(0x4);
  _bss_start = .;
  .tbss : { *(.tbss .tbss.*) }
  .bss : { *(.bss .bss.*) }
  .sbss : { *(.sbss .sbss.*) }
  . = ALIGN(0x8);
  _bss_end = .;
  _heap_start = .;
  __heap_start = .;
  . = . + 0x02000000;
  . = ALIGN(0x8);
  _heap_end = .;
  __heap_end = .;
  . = 0x84000000;
  _stack_top = .;
}
