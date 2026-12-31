report=https://github.com/enjoy-digital/litex/issues/2888
project=enjoy-digital/litex
commit=71ac211488fbd5edb8a544b5992269db70602b90
pull="2883 b11e0e22fa8a8fa00a9fdfb0bec3f2e4a8784aad"      # the change is made for this pull request of another developer
tools="python3"      # the simulator is part of Migen, the language that LiteX is written in

result='cases wrong$'
before='6 of 6 cases wrong'
after='0 of 6 cases wrong'

prepare() { fetch migen m-labs/migen 4c2ae8dfeea37f235b52acb8166f12acaaae4f7c; }

run_test() {
  cp "$dir/axi_down_bursts.py" .
  PYTHONPATH=.:../migen python3 axi_down_bursts.py
}
