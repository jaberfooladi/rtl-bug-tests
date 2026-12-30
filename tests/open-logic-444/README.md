# open-logic: a word offered to the SPI slave between two bursts is lost

Report: https://github.com/open-logic/open-logic/issues/444, pull request: https://github.com/open-logic/open-logic/pull/445

With `SpiCpha_g = 1` and `ConsecutiveTransactions_g = true`, `olo_intf_spi_slave` still says that it is ready for a word after chip select went high.
It takes every word that is offered then and stores none, and the master reads zeros in the next burst.

- `test_bench.diff` changes two lines of the project's own test bench: its SPI master no longer moves the clock while chip select rises, and the test
  goes on after the first failed check. The test case `SimpleTransactions` then fails in 3 of its 16 configurations.
- `change.diff` takes the ready signal back when chip select goes high, and reports a word that came in this very clock as aborted. The pull
  request has the same change with two test cases of its own.
