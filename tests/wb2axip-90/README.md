# wb2axip: words are lost, but acknowledged, once 32 requests are open

Report: https://github.com/ZipCPU/wb2axip/issues/90

`wbdown` connects a wide Wishbone bus to a narrow one. When 32 requests are open on the narrow side, its return FIFO is full and words are lost: a
write does not reach the memory or only in part, and a read returns wrong data. The master still gets its ACK and no ERR. Memories that answer within
32 clocks are not affected.

- `tb_wbdown.v` writes 20 words in one burst and reads 20 in another, in four set-ups: from 512, 128 and 64 to 32 bits with a memory that answers after
  40 clocks, and from 512 to 32 bits with a memory in a slower clock behind `wbxclk`. 59 of the 160 words are lost or wrong. It is the test of the report.
- `change.diff` changes three lines: a word moves on only when the bus has taken its request.
