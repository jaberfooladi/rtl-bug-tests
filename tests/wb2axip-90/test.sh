report=https://github.com/ZipCPU/wb2axip/issues/90
project=ZipCPU/wb2axip
commit=2e8d3bc2d26ddc33d1881022a2a2b9d3f0c16b9b
tools="iverilog"

result='words lost or wrong$'
before='59 of 160 words lost or wrong'
after='0 of 160 words lost or wrong'

run_test() {      # the bench prints one line for each of its four set-ups; the last line here is their sum
  cp "$dir/tb_wbdown.v" .
  iverilog -g2012 -o t tb_wbdown.v rtl/{wbdown,sfifo,wbxclk,afifo}.v && ./t > t.txt && cat t.txt &&
    awk '/ to 32 bits.* writes lost/ {n++; for (i = 2; i < NF; i++) if ($i == "of") {a += $(i-1); b += $(i+1)}}
         END {if (n == 4) print a " of " b " words lost or wrong"}' t.txt
}
