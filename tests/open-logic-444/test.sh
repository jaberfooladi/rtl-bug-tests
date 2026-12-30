report=https://github.com/open-logic/open-logic/issues/444
project=open-logic/open-logic
commit=44b0eb66f63ef17f39e7968ed61f0ff15ab64dbc
tools="ghdl"
modules="vunit jinja2 numpy scipy matplotlib"      # what the project's sim/run.py needs, see requirements.txt

result='configurations fail$'
before='3 of 16 configurations fail'
after='0 of 16 configurations fail'

prepare() { again git -C original submodule update -q --init --depth 1; }

# The project's own test bench. In its test case SimpleTransactions, the SPI master now leaves the clock alone until chip select is high.
run_test() {
  git apply "$dir/test_bench.diff" && cd sim || return 1
  python3 run.py -m -p 4 "olo_tb.olo_intf_spi_slave_tb.*.SimpleTransactions" > run.log 2>&1; cat run.log; echo
  tr -d '\033' < run.log | sed 's/\[[0-9;]*m//g' | awk '$1 == "pass" && $3 == "of" {all = $4; pass = $2} END {if (all) print all - pass " of " all " configurations fail"}'
}
