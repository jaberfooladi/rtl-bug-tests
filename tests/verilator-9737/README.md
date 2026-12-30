# Verilator: a left-justified column in `$display` changes all columns after it

Report: https://github.com/verilator/verilator/issues/9737

A minus in a format, as in `%-4s`, makes one column left-justified. Verilator's runtime library keeps the minus switched on for the rest of the format,
so `%b` and `%h` lose their leading zeros and `%4s` is left-justified too: `05` is printed as `5`. Only printed text is wrong, the simulated design is not.

- `tb.cpp` calls the library with the format of the report, in the way Verilator itself calls it, and compares the four columns. The library is compiled
  from the project's sources, so Verilator does not have to be installed.
- `t_display_left.v` is the example of the report. With an installed Verilator: `verilator --binary t_display_left.v && obj_dir/Vt_display_left`. Icarus
  Verilog prints the expected line.
- `change.diff` switches the minus off at the start of each column, as the library already does with the width.

Repaired in the project on 30 December 2026 with the same line
([commit e4a8937](https://github.com/verilator/verilator/commit/e4a89373ff1037ab77f79d983a684b050eca6863)). The test here uses the version before it.
