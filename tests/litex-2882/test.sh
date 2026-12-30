report=https://github.com/enjoy-digital/litex/issues/2882
project=enjoy-digital/litex
commit=71ac211488fbd5edb8a544b5992269db70602b90
tools="python3"      # the simulator is part of Migen, the language that LiteX is written in

result='cases wrong$'
before='4 of 4 cases wrong'
after='0 of 4 cases wrong'

prepare() { fetch migen m-labs/migen 4c2ae8dfeea37f235b52acb8166f12acaaae4f7c; }

run_test() {
  cp "$dir/axi_down_write.py" .
  PYTHONPATH=.:../migen python3 axi_down_write.py
}
