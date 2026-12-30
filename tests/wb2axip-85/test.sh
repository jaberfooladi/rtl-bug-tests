report=https://github.com/ZipCPU/wb2axip/issues/85
project=ZipCPU/wb2axip
commit=2e8d3bc2d26ddc33d1881022a2a2b9d3f0c16b9b
tools="iverilog"

result='beats wrong$'
before='66 of 128 beats wrong'
after='0 of 128 beats wrong'

run_test() {
  cp "$dir/tb_rd.v" .
  iverilog -g2012 -o t tb_rd.v rtl/{axim2wbsp,aximrd2wbsp,aximwr2wbsp,axi_addr,wbarbiter,skidbuffer,sfifo}.v && ./t
}
