# LiteX: a FIXED or long burst hangs the master while an earlier write is still open

Report: https://github.com/enjoy-digital/litex/issues/2888

`AXIDownConverter` connects a wide AXI bus with a narrow one. FIXED bursts from 2 beats on, and INCR bursts of more than 256 beats on the narrow side,
take a path of their own. The converter accepts such a burst while earlier ones are still open. On LiteX's default bus a 64-bit master then gets no
answer to either write any more. With a memory in another clock domain, both answers carry the ID of the second write. In reads, RLAST comes on the
wrong beats. One after the other, the same bursts are right.

- `axi_down_bursts.py` requests the second burst right after the first, in six cases from 64 to 32 bit. It is the test of the report and runs in the
  simulator of Migen, so Python is enough.
- `change.diff` lets such a burst wait until the earlier ones are finished. It also adds a test to the project's `test_axi.py`.

**The change needs [pull request 2883](https://github.com/enjoy-digital/litex/pull/2883)** of another developer, which was open when the report was
sent. That one repairs the error of [2882](../litex-2882), but not this one. So `run.sh` runs the six cases three times: on the project as it is, with
2883 only, and with 2883 and the change.

I found no CPU or core in LiteX that sends such bursts. A DMA of another project that is set to bursts of 256 beats does.
