# neorv32: a DMA transfer starts before its configuration word is there

Report: https://github.com/stnolting/neorv32/issues/1741

The three words of a DMA transfer go through a FIFO. If software writes them while the transfer before is still running, the DMA can start after the
second word. It then takes an old entry of the FIFO as configuration, overwrites other memory and stays busy.

- `dma_tb.vhd` starts a transfer A of 1 to 24 words and writes the three words of a transfer B while A runs. In 9 of the 24 cases A ends
  while the words of B are still on their way, and all nine go wrong. This is the DMA block alone and needs nothing but GHDL. The report has a C
  program that shows the same on the whole processor, in the project's own test bench.
- `change.diff` makes the DMA wait for the third word, as it does for the other two, and lets software stop it while it waits.
