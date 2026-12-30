report=https://github.com/AngeloJacobo/UberDDR3/issues/52
project=AngeloJacobo/UberDDR3
commit=8421f916c76f165d271704ad088f4a0ca7e4e3ca
paths="/rtl/ /testbench/*.sv /testbench/*.vh /testbench/models/"
tools="iverilog"

result='reads wrong, '
before='4608 of 4608 reads wrong, 4 on purpose'
after='4 of 4608 reads wrong, 4 on purpose'

# The project's own simulation (testbench/icarus_sim/sim_icarus.sh) with one cancelled read in front of its reads.
# Only the folder for the contents of the simulated memory is a different one, not /tmp.
run_test() {
  git apply "$dir/test_bench.diff" || return 1
  cd testbench && mkdir memory || return 1
  iverilog -g2012 -DNO_TEST_MODEL -DSIM_MODEL -s ddr3_dimm_micron_sim -I . -o sim ddr3_dimm_micron_sim.sv ddr3.sv models/*.v \
    ../rtl/ddr3_top.v ../rtl/ddr3_controller.v ../rtl/ddr3_phy.v ddr3_module.sv && vvp -n sim "+model_data+$PWD/memory" | tee sim.log | grep -A5 SUMMARY
  count() { sed -n "s/^Number of $1 = *\([0-9]*\).*/\1/p" sim.log | tail -1; }
  echo "$(count Fails) of $(count Reads) reads wrong, $(count 'Injected Errors') on purpose"
}
