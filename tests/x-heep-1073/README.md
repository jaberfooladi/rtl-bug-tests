# x-heep: in address mode the DMA puts bytes and half-words into the wrong byte of the word

Report: https://github.com/x-heep/x-heep/issues/1073

In address mode the DMA takes the destination of every unit from a list. The word is right, but the byte in the word is picked from a pointer that this
mode does not use. Transfers of whole words are not affected.

- `tb_address_mode.sv` programs one channel of the DMA in the order of the project's driver and compares the memory. It has the three cases of the C
  program in the report, which runs on the whole chip and needs a RISC-V compiler. This one needs only Verilator.
- `generated` holds the register files that the generators of x-heep write for its default configuration, because they are not in its repository.
- `change.diff` picks the byte from the address in the list.
