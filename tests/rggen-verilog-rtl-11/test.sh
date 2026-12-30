report=https://github.com/rggen/rggen-verilog-rtl/issues/11
project=rggen/rggen-verilog-rtl
commit=88f24596a5f623d2d49de6337c6f6bb1fee2a6eb
tools="iverilog"

result='^Errors of the inner block'
before='Errors of the inner block: 4, seen on the outer bus: 0'
after='Errors of the inner block: 4, seen on the outer bus: 4'

run_test() {
  cp "$dir/tb_error_status.v" .
  iverilog -g2012 -I. -s tb -o tb.vvp *.v && vvp -n tb.vvp
}
