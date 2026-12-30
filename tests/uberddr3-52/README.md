# UberDDR3: after a cancelled request the reads return the wrong words

Report: https://github.com/AngeloJacobo/UberDDR3/issues/52

A Wishbone master may cancel a request by lowering CYC. If it does so in one of the last clocks before the acknowledge, two buffers of the read path get
out of step, and from then on every read returns the word of the read before it. Only designs with a master that cancels requests are affected.

- `test_bench.diff` adds one cancelled read to the project's own simulation, in front of its 4608 reads. All of them are then wrong.
- `change.diff` sets both buffers back when a request is cancelled. What stays are the 4 errors that the test bench puts in on purpose.
