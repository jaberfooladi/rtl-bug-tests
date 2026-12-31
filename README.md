# Tests for my bug reports in open chip design projects

[![tests](https://github.com/jaberfooladi/rtl-bug-tests/actions/workflows/tests.yml/badge.svg)](https://github.com/jaberfooladi/rtl-bug-tests/actions/workflows/tests.yml)

Each folder in `tests/` belongs to one report that I sent to an open project: thirteen reports to nine hardware designs and two tools. It holds a small test that shows
the error and the change that I proposed. One command fetches the projects from GitHub at the commit of the report, runs every test, makes the change
and runs it again:

```sh
git clone https://github.com/jaberfooladi/rtl-bug-tests
cd rtl-bug-tests
./run.sh
```

It takes about five minutes, installs nothing and works in a temporary folder. `./run.sh wb2axip-85` runs a single test.

| Report | What goes wrong | The test, as it is | With the change | State |
|---|---|---|---|---|
| [wb2axip 85](https://github.com/ZipCPU/wb2axip/issues/85) | AXI to Wishbone bridge: read bursts return words from the wrong addresses when the master is slow | [66 of 128 beats wrong](tests/wb2axip-85) | 0 | ![state of the report](https://img.shields.io/github/issues/detail/state/ZipCPU/wb2axip/85?label=report) |
| [wb2axip 90](https://github.com/ZipCPU/wb2axip/issues/90) | Bridge from a wide to a narrow Wishbone bus: words are lost, but acknowledged, once 32 requests are open | [59 of 160 words lost or wrong](tests/wb2axip-90) | 0 | ![state of the report](https://img.shields.io/github/issues/detail/state/ZipCPU/wb2axip/90?label=report) |
| [neorv32 1741](https://github.com/stnolting/neorv32/issues/1741) | RISC-V processor, DMA: a transfer starts before its configuration word is there and overwrites other memory | [9 of 24 transfer lengths go wrong](tests/neorv32-1741) | 0 | ![state of the report](https://img.shields.io/github/issues/detail/state/stnolting/neorv32/1741?label=report) |
| [LiteX 2882](https://github.com/enjoy-digital/litex/issues/2882) | AXI down converter: write data that come with or before their address are lost or land in a wrong word | [4 of 4 cases wrong](tests/litex-2882) | 0 | ![state of the report](https://img.shields.io/github/issues/detail/state/enjoy-digital/litex/2882?label=report) |
| [LiteX 2888](https://github.com/enjoy-digital/litex/issues/2888) | AXI down converter: a FIXED or long burst, requested while an earlier one is still open, hangs the master or mixes up the answers | [6 of 6 cases wrong](tests/litex-2888) | 0, on top of [2883](https://github.com/enjoy-digital/litex/pull/2883) | ![state of the report](https://img.shields.io/github/issues/detail/state/enjoy-digital/litex/2888?label=report) |
| [open-logic 444](https://github.com/open-logic/open-logic/issues/444) | SPI slave: a word offered between two bursts is lost | [3 of 16 configurations fail](tests/open-logic-444) | 0 | ![state of the report](https://img.shields.io/github/issues/detail/state/open-logic/open-logic/444?label=report) [![state of the pull request](https://img.shields.io/github/pulls/detail/state/open-logic/open-logic/445?label=pull%20request)](https://github.com/open-logic/open-logic/pull/445) |
| [x-heep 1073](https://github.com/x-heep/x-heep/issues/1073) | RISC-V microcontroller, DMA in address mode: bytes and half-words land in the wrong byte of the word | [3 of 3 cases wrong](tests/x-heep-1073) | 0 | ![state of the report](https://img.shields.io/github/issues/detail/state/x-heep/x-heep/1073?label=report) |
| [UberDDR3 52](https://github.com/AngeloJacobo/UberDDR3/issues/52) | DDR3 controller: after one cancelled request, every later read returns the word of the read before it | [4608 of 4608 reads wrong](tests/uberddr3-52) | 4, which the test bench spoils on purpose | ![state of the report](https://img.shields.io/github/issues/detail/state/AngeloJacobo/UberDDR3/52?label=report) |
| [obi 54](https://github.com/pulp-platform/obi/issues/54) | Atomics on the OBI bus: a store-conditional succeeds although another hart has written a byte of the word | [4 of 7 stores lost](tests/obi-54) | 0 | ![state of the report](https://img.shields.io/github/issues/detail/state/pulp-platform/obi/54?label=report) |
| [rggen-verilog-rtl 11](https://github.com/rggen/rggen-verilog-rtl/issues/11) | Register generator: the error status of an external register does not reach the bus | [0 of 4 errors arrive](tests/rggen-verilog-rtl-11) | 4 of 4 | ![state of the report](https://img.shields.io/github/issues/detail/state/rggen/rggen-verilog-rtl/11?label=report) |
| [taxi 68](https://github.com/fpganinja/taxi/issues/68) | APB interconnects: a peripheral that holds PREADY high never gets its access phase, so writes are lost without an error | [16 of 32 writes lost](tests/taxi-68) | 0 | ![state of the report](https://img.shields.io/github/issues/detail/state/fpganinja/taxi/68?label=report) |
| [OpenROAD-flow-scripts 5065](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/issues/5065) | AutoTuner of the chip design flow: the upper end of a range is never tried, and two searches stop | [12 of 15 ranges wrong](tests/openroad-flow-scripts-5065) | 0 | ![state of the report](https://img.shields.io/github/issues/detail/state/The-OpenROAD-Project/OpenROAD-flow-scripts/5065?label=report) |
| [Verilator 9737](https://github.com/verilator/verilator/issues/9737) | Simulator, `$display`: a left-justified column changes all columns after it | [3 of 4 columns wrong](tests/verilator-9737) | 0 | ![state of the report](https://img.shields.io/github/issues/detail/state/verilator/verilator/9737?label=report) |

Three of the errors have been confirmed by the maintainers themselves, and two of them are repaired with the change proposed in the report: Verilator
[three hours later](https://github.com/verilator/verilator/commit/e4a89373ff1037ab77f79d983a684b050eca6863), UberDDR3
[within two days](https://github.com/AngeloJacobo/UberDDR3/commit/07a785744129bf80cc92fe5a7a93bcbffb21c785). The maintainer of NEORV32
[agrees](https://github.com/stnolting/neorv32/issues/1741#issuecomment-8227651870) and asked for a pull request, which
[is open](https://github.com/stnolting/neorv32/pull/1756).

Other developers have confirmed two more. For wb2axip 85, another user of the library found
[the same cause and the same line](https://github.com/ZipCPU/wb2axip/issues/88) independently. For LiteX 2882, another developer opened
[a pull request with the repair](https://github.com/enjoy-digital/litex/pull/2883). The maintainer of open-logic asked for a pull request with a test,
and [it is open](https://github.com/open-logic/open-logic/pull/445).

## What you need

`git`, `bash` and these free tools. `run.sh` uses what it finds and says which tests it had to leave out.

| Tool | Tests |
|---|---|
| [Icarus Verilog](https://github.com/steveicarus/iverilog) | wb2axip, UberDDR3, rggen-verilog-rtl |
| [Verilator](https://github.com/verilator/verilator), 5.020 or newer | obi, x-heep; taxi needs 5.032 or newer |
| [GHDL](https://github.com/ghdl/ghdl) | neorv32, open-logic |
| A C++ compiler | Verilator, whose runtime library is compiled from its sources |
| Python 3 | LiteX; with the packages of `requirements.txt` also open-logic and OpenROAD-flow-scripts |

On Ubuntu 24.04, `apt install git iverilog verilator ghdl python3-venv` is enough for all tests but taxi. The
[OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build) has all three simulators in one download for Linux and macOS, new enough for every test.
The Python packages:

```sh
python3 -m venv venv && . venv/bin/activate && pip install -r requirements.txt
```

## Is the error still there?

`./run.sh --latest` runs the tests on the newest commit of each project, without my change. The numbers above are for the commit of the report.

## Good to know

- All of this is simulation. I have not seen any of these errors on an FPGA or a chip.
- Most of the errors need a certain setting or an unusual but allowed use. The page of each test says when it happens.
- For neorv32 and x-heep the reports have a C program for the whole chip. Here the same cases run on the DMA block alone, which needs no RISC-V compiler
  and takes seconds.

These projects are open, documented and come with their own tests. That is why the errors could be found and checked at all. Thanks to their authors.

## Licence

The tests and scripts are under the MIT licence. The files `change.diff` and `test_bench.diff` change files of the projects and come under the licence of
that project, and `tests/x-heep-1073/generated` is made by the generators of x-heep: see [LICENSES.md](LICENSES.md).
