# LiteX: write data that come with or before their address are lost

Report: https://github.com/enjoy-digital/litex/issues/2882

`AXIDownConverter` connects a wide AXI bus with a narrow one. It picks the way of the write data by the last command it has accepted, not by the
command that the data belong to. If data come before their address, or while an earlier write is still open, words are sent twice, get lost or land
in a wrong place, mostly with the answer OKAY.

- `axi_down_write.py` sends four pairs of short writes through a converter from 64 to 32 bit and compares the memory. All four go wrong. It is the
  test of the report and runs in the simulator of Migen, so Python is enough.
- `change.diff` lets data wait until their command is known. It also adds a test to the project's `test_axi.py`.

Another developer opened a pull request with the repair and a test: https://github.com/enjoy-digital/litex/pull/2883
