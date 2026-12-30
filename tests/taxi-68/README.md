# taxi: the APB interconnects leave out the access phase if a peripheral holds PREADY high

Report: https://github.com/fpganinja/taxi/issues/68

`taxi_apb_interconnect` and `taxi_apb_interconnect_1s` take a high `PREADY` in the setup cycle for the end of the access. The bus allows a peripheral
that needs no wait states to tie `PREADY` high. Behind these two blocks it never sees an access phase, so it stores nothing, and no error is reported.

- `tb_apb_pready_high.sv` writes to two peripherals behind each block, and then reads. One ties `PREADY` high, the other raises it one cycle after
  `PSEL`. All 16 writes to the first one are lost. It is the test of the report.
- `change.diff` lets an access end only in the access phase. The peripherals of taxi itself raise `PREADY` later, so they never see the error.
