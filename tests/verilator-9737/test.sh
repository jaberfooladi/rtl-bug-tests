# Runtime library of Verilator: the minus of one column in $display stays on for all columns after it.
# The library is compiled from the project's sources, so Verilator itself is not needed. t_display_left.v is the
# example of the report, for a Verilator that is installed: verilator --binary t_display_left.v && obj_dir/Vt_display_left
project=verilator/verilator
commit=cc0cb5ce7395cc6f8f900d6190dc7c0f7cf11611
report=https://github.com/verilator/verilator/issues/9737
tools="c++"
paths="/include/ !/include/gtkwave/"
result='of 4 columns wrong$'
before="3 of 4 columns wrong"
after="0 of 4 columns wrong"
run_test() {
  sed -e 's/@PACKAGE_NAME@/Verilator/; s/@PACKAGE_VERSION@/0/; s/@VERILATOR_VERSION_INTEGER@/0/' include/verilated_config.h.in > include/verilated_config.h
  c++ -std=c++17 -Iinclude -Iinclude/vltstd "$dir/tb.cpp" include/verilated.cpp include/verilated_threads.cpp -o tb -pthread && ./tb
}
