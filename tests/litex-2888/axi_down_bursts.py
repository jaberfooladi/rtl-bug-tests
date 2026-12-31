# Two bursts of a 64-bit AXI master to a 32-bit SRAM, the second one requested right after the first one.
# Run in the LiteX folder: python3 axi_down_bursts.py
import logging

from migen import *

from litex.gen import *
from litex.soc.integration.soc import SoCBusHandler, SoCRegion
from litex.soc.interconnect import wishbone
from litex.soc.interconnect.axi import *

logging.disable(logging.INFO)

class DUT(LiteXModule): # The bus handler puts in the AXIDownConverter and what comes behind it.
    def __init__(self, crossing):
        self.cd_sys  = ClockDomain()
        self.cd_slow = ClockDomain()
        self.master  = AXIInterface(data_width=64, address_width=32, id_width=4)
        init         = [4*i for i in range(0x800)] # Every word holds its own address.
        if crossing: # 64-bit AXI bus, the SRAM is in another clock domain.
            self.bus  = SoCBusHandler(standard="axi", data_width=64)
            axi       = AXIInterface(data_width=32, address_width=32, id_width=4)
            self.sram = ClockDomainsRenamer("slow")(AXISRAM(0x2000, init=init, bus=axi))
        else: # Default bus: 32-bit Wishbone.
            self.bus  = SoCBusHandler()
            self.sram = wishbone.SRAM(0x2000, init=init)
        self.bus.add_master("dma", self.master)
        self.bus.add_slave("sram", self.sram.bus, SoCRegion(origin=0, size=0x2000), clock_domain="slow" if crossing else None)

def run(crossing, read, burst_type, length):
    dut     = DUT(crossing)
    master  = dut.master
    command = master.ar if read else master.aw
    bursts  = [(1, 0x0000, BURST_INCR, 4), (2, 0x1000, burst_type, length)] # ID, address, type, beats.
    beats   = [] # ID, data, last.
    memory  = {}
    for id, addr, burst, n in bursts:
        for i in range(n):
            a = addr + (8*i if burst == BURST_INCR else 0)
            memory[a] = (a + 4) << 32 | a if read else id << 60 | i << 32 | id << 28 | i
            beats.append((id, memory[a], int(i == n - 1)))
    accepted, responses, datas, wrong = [], [], [], []

    def main():
        yield master.b.ready.eq(1)
        yield master.r.ready.eq(1)
        yield command.size.eq(3)
        for id, addr, burst, n in bursts:
            yield command.id.eq(id)
            yield command.addr.eq(addr)
            yield command.burst.eq(burst)
            yield command.len.eq(n - 1)
            yield command.valid.eq(1)
            yield
            while not (yield command.ready):
                yield
            yield command.valid.eq(0)
            accepted.append(id)
        for _ in range(500 + 20*length):
            if len(responses) == 2 or len(datas) == len(beats):
                break
            yield
        for _ in range(50):
            yield
        for a, data in memory.items():
            if ((yield dut.sram.mem[a//4 + 1]) << 32 | (yield dut.sram.mem[a//4])) != data:
                wrong.append(a)

    @passive
    def write_datas(): # Only after their address has been accepted.
        for id, data, last in [] if read else beats:
            while id not in accepted:
                yield
            yield master.w.data.eq(data)
            yield master.w.strb.eq(0xff)
            yield master.w.last.eq(last)
            yield master.w.valid.eq(1)
            yield
            while not (yield master.w.ready):
                yield
            yield master.w.valid.eq(0)

    @passive
    def monitor():
        while True:
            if (yield master.b.valid) and (yield master.b.ready):
                responses.append((yield master.b.id))
            if (yield master.r.valid) and (yield master.r.ready):
                datas.append(((yield master.r.id), (yield master.r.data), (yield master.r.last)))
            yield

    run_simulation(dut, {"sys": [main(), write_datas(), monitor()]}, clocks={"sys": 10, "slow": 10})
    kind = "read" if read else "write"
    print(f"{'clock crossing' if crossing else 'default bus'}, {kind} INCR x4, {kind} {'INCR' if burst_type == BURST_INCR else 'FIXED'} x{length}: ", end="")
    if read:
        print("last on beats {}, expected {}".format(*[[n for n, beat in enumerate(b, 1) if beat[2]] for b in (datas, beats)]))
        return datas != beats
    print(f"responses for the IDs {responses}, expected [1, 2]")
    return responses != [1, 2] or wrong != []

cases = [
    (False, False, BURST_FIXED, 2),
    (False, False, BURST_INCR, 130),
    (False, True,  BURST_FIXED, 2),
    (False, True,  BURST_INCR, 130),
    (True,  False, BURST_FIXED, 2),
    (True,  True,  BURST_FIXED, 2),
]
print("{} of {} cases wrong".format(sum([run(*case) for case in cases]), len(cases)))
