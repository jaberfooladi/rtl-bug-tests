report=https://github.com/fpganinja/taxi/issues/68
project=fpganinja/taxi
commit=cc70b270b910d369ab1ad7b3855e76399fd461f1
paths="/src/apb/rtl/ /src/prim/rtl/"
tools="verilator"
verilator=5.032      # 5.026 cannot read the interfaces of taxi; the project itself uses 5.050

result='writes lost$'
before='16 of 32 writes lost'
after='0 of 32 writes lost'

run_test() {
  cp "$dir/tb_apb_pready_high.sv" .
  verilator --binary --timing -j 2 -Wno-fatal -Wno-lint -Wno-style --top-module tb \
    src/apb/rtl/{taxi_apb_if,taxi_apb_interconnect,taxi_apb_interconnect_1s}.sv src/prim/rtl/{taxi_penc,taxi_arbiter}.sv tb_apb_pready_high.sv && obj_dir/Vtb > lines.txt
  cat lines.txt
  awk -F': ' '/writes arrive/ {split($2, w, " "); got += w[1]; all += w[3]} END {if (all) print all - got " of " all " writes lost"}' lines.txt
}
