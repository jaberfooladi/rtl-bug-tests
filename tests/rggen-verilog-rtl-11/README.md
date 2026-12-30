# rggen-verilog-rtl: the error status of an external register does not reach the bus

Report: https://github.com/rggen/rggen-verilog-rtl/issues/11

With `ERROR_STATUS = 1` a register block should pass on the errors of a block behind it. The status has two bits, but the adapter keeps space for one, so an
error arrives as OKAY. With the default, `ERROR_STATUS = 0`, nothing changes.

- `tb_error_status.v` connects two register blocks as in the project's sample test bench and reads and writes an address that the inner one does not have, over
  APB and AXI4-Lite. None of the four errors is seen on the outer bus. It is the test of the report.
- `change.diff` makes space for the second bit. The other editions of the library (SystemVerilog, Veryl, VHDL) already have it.
