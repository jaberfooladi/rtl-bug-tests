report=https://github.com/stnolting/neorv32/issues/1741
project=stnolting/neorv32
commit=fba2ee49b1e69e9efa8618c5558bf9a9676d0a0d
tools="ghdl"

result='lengths go wrong$'
before='9 of 24 lengths go wrong'
after='0 of 24 lengths go wrong'

run_test() {
  cp "$dir/dma_tb.vhd" .
  ghdl -a --std=08 --work=neorv32 rtl/core/neorv32_package.vhd rtl/core/neorv32_prim.vhd rtl/core/neorv32_dma.vhd &&
    ghdl -a --std=08 dma_tb.vhd && ghdl -e --std=08 dma_tb && ghdl -r --std=08 dma_tb
}
