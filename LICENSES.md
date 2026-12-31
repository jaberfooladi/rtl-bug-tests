# Licences of the files that come from the projects

The tests and scripts of this repository are under the MIT licence (LICENSE). A `change.diff` or `test_bench.diff` changes files of a project and
quotes a few of their lines, so it is under the licence of these files:

| Folder | Project | Copyright | Licence |
|---|---|---|---|
| wb2axip-85 | [ZipCPU/wb2axip](https://github.com/ZipCPU/wb2axip) | Gisselquist Technology, LLC | Apache-2.0 |
| wb2axip-90 | [ZipCPU/wb2axip](https://github.com/ZipCPU/wb2axip) | Gisselquist Technology, LLC | Apache-2.0 |
| neorv32-1741 | [stnolting/neorv32](https://github.com/stnolting/neorv32) | NEORV32 contributors, Stephan Nolting | BSD-3-Clause |
| litex-2882 | [enjoy-digital/litex](https://github.com/enjoy-digital/litex) | Florent Kermarrec, Antmicro | BSD-2-Clause |
| litex-2888 | [enjoy-digital/litex](https://github.com/enjoy-digital/litex) | Florent Kermarrec, Antmicro | BSD-2-Clause |
| open-logic-444 | [open-logic/open-logic](https://github.com/open-logic/open-logic) | Oliver Bruendler | PSI HDL Library License 1.0 (LGPL with an exception for FPGA use) |
| x-heep-1073 | [x-heep/x-heep](https://github.com/x-heep/x-heep) | EPFL | Apache-2.0 WITH SHL-2.1 |
| uberddr3-52 | [AngeloJacobo/UberDDR3](https://github.com/AngeloJacobo/UberDDR3) | Angelo Jacobo | GPL-3.0-or-later |
| obi-54 | [pulp-platform/obi](https://github.com/pulp-platform/obi) | ETH Zurich and University of Bologna | SHL-0.51 |
| rggen-verilog-rtl-11 | [rggen/rggen-verilog-rtl](https://github.com/rggen/rggen-verilog-rtl) | Taichi Ishitani | MIT |
| taxi-68 | [fpganinja/taxi](https://github.com/fpganinja/taxi) | FPGA Ninja, LLC | CERN-OHL-S-2.0 |
| openroad-flow-scripts-5065 | [OpenROAD-flow-scripts](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts) | The Regents of the University of California | BSD-3-Clause |
| verilator-9737 | [verilator/verilator](https://github.com/verilator/verilator) | Wilson Snyder and contributors | LGPL-3.0-only or Artistic-2.0 |

`tests/x-heep-1073/generated` holds two files that the generators of x-heep write for its default configuration, unchanged: `dma_reg_pkg.sv` and
`dma_reg_top.sv` (lowRISC contributors, Apache-2.0).

Everything else is fetched from the projects when a test runs and is not part of this repository.
