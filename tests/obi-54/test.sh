report=https://github.com/pulp-platform/obi/issues/54
project=pulp-platform/obi
commit=f29d4cc421248dfb5c32986bbf9918e2a1ca7556
tools="verilator"

result='stores of hart 1 lost$'
before='4 of 7 stores of hart 1 lost'
after='0 of 7 stores of hart 1 lost'

prepare() { fetch common_cells pulp-platform/common_cells 9afda9abb565971649c2aa0985639c096f351171; }      # 1.38.0, the version that obi names

run_test() {
  cp "$dir/tb_byte_store.sv" .
  C=../common_cells
  verilator --binary --timing -j 2 -Wno-fatal -Wno-lint -Wno-style --top-module tb -Iinclude -I$C/include \
    $C/src/{cf_math_pkg,lzc,fifo_v3,stream_fifo,credit_counter}.sv src/{obi_pkg,obi_intf,obi_atop_resolver}.sv tb_byte_store.sv && obj_dir/Vtb
}
