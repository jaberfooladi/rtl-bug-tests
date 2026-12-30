# wb2axip: read bursts return words from the wrong addresses

Report: https://github.com/ZipCPU/wb2axip/issues/85

`aximrd2wbsp`, the reading half of the AXI to Wishbone bridge `axim2wbsp`, returns words from the wrong addresses when the AXI master takes the
data more slowly than the Wishbone bus delivers them. RRESP is OKAY all the time, so nothing tells the master.

- `tb_rd.v` reads one burst of 128 words with RREADY high in every second clock, all parameters at their defaults. From beat 62 on, 66 beats
  are wrong. It is the test of the report.
- `change.diff` changes one line: the address moves on only together with a request.

Another user of the library found the same cause and the same line independently: https://github.com/ZipCPU/wb2axip/issues/88
