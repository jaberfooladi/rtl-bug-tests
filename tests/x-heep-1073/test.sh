report=https://github.com/x-heep/x-heep/issues/1073
project=x-heep/x-heep
commit=faf08797e6b1a42fcbdb0dce1c84523028c65691
paths="/hw/vendor/xheep/dma/ /hw/core-v-mini-mcu/include/ /hw/vendor/pulp_platform/common_cells/ /hw/vendor/pulp_platform/register_interface/ /hw/vendor/pulp_platform/tech_cells_generic/"
tools="verilator"

result='cases wrong$'
before='3 of 3 cases wrong'
after='0 of 3 cases wrong'

run_test() {
  local gen=$dir/generated dma=hw/vendor/xheep/dma/rtl pulp=hw/vendor/pulp_platform
  local prim=$pulp/register_interface/vendor/lowrisc_opentitan/src
  cp "$dir/tb_address_mode.sv" "$gen"/* .
  printf '`define %s\n' ADDR_MODE_EN SUBADDR_MODE_EN HW_FIFO_MODE_EN ZERO_PADDING_EN > dma_conf.svh      # default configuration: all options on
  verilator --binary --timing -j 2 -Wno-fatal -Wno-lint -Wno-style --top-module tb -I. -I$pulp/common_cells/include -I$pulp/register_interface/include \
    hw/core-v-mini-mcu/include/xheep_{obi,reg,fifo}_pkg.sv $pulp/register_interface/src/reg_intf.sv $pulp/common_cells/src/fifo_v3.sv \
    $pulp/tech_cells_generic/src/rtl/tc_clk.sv $prim/prim_subreg_arb.sv $prim/prim_subreg.sv $prim/prim_subreg_ext.sv dma_reg_pkg.sv dma_reg_top.sv \
    $dma/dma_pkg.sv $dma/dma_units/dma_{processing,read,read_addr,write}_unit.sv $dma/dma_units/dma_buffer_unit/dma_buffer_{fifos,control,unit}.sv \
    $dma/dma.sv tb_address_mode.sv && obj_dir/Vtb
}
