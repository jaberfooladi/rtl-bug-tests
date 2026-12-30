# Single-beat writes through AXIDownConverter, 64 to 32 bit. Run in the LiteX folder: python3 axi_down_write.py
from migen import *

from litex.gen import *
from litex.soc.interconnect.axi import *

class DUT(LiteXModule):
    def __init__(self):
        self.wide      = AXIInterface(data_width=64, address_width=32, id_width=4)
        self.narrow    = AXIInterface(data_width=32, address_width=32, id_width=4)
        self.converter = AXIDownConverter(self.wide, self.narrow)

def word(addr): # Every 32-bit word is written with its own address.
    return 0xd0000000 | addr

def write(wide, addr, size, ahead=0): # The data come `ahead` cycles before the address. Returns when both are accepted.
    base = addr & ~7
    yield wide.aw.addr.eq(addr)
    yield wide.aw.size.eq(log2_int(size))
    yield wide.aw.burst.eq(BURST_INCR)
    yield wide.w.data.eq(word(base + 4) << 32 | word(base))
    yield wide.w.strb.eq((2**size - 1) << (addr - base))
    yield wide.w.last.eq(1)
    yield wide.w.valid.eq(1)
    for cycle in range(100):
        if cycle == ahead:
            yield wide.aw.valid.eq(1)
        yield
        if cycle > ahead and not ((yield wide.aw.valid) or (yield wide.w.valid)):
            return
        for channel in [wide.aw, wide.w]:
            if (yield channel.valid) and (yield channel.ready):
                yield channel.valid.eq(0)

def run(ahead, wait, first, second):
    later = [(0x400, 8), (0x408, 8), (0x410, 8)]
    commands, datas, memory, responses, in_time = [], [], {}, [], []

    def master(dut):
        yield dut.wide.b.ready.eq(1)
        yield from write(dut.wide, *first, ahead)
        for _ in range(wait):
            yield
        yield from write(dut.wide, *second)
        for _ in range(50):
            yield
        in_time.extend(responses)
        for addr, size in later: # One at a time.
            yield from write(dut.wide, addr, size)
            for _ in range(50):
                yield

    @passive
    def monitor(dut):
        aw, w, b = dut.narrow.aw, dut.narrow.w, dut.wide.b
        while True:
            if (yield aw.valid) and (yield aw.ready):
                commands.append(((yield aw.addr), (yield aw.len) + 1))
            if (yield w.valid) and (yield w.ready):
                datas.append(((yield w.data), (yield w.strb)))
            if (yield b.valid) and (yield b.ready):
                responses.append((yield b.resp))
            yield

    @passive
    def slave(dut): # Accepts addresses and datas independently, responds 4 cycles after the last data.
        yield dut.narrow.aw.ready.eq(1)
        yield dut.narrow.w.ready.eq(1)
        while True:
            if commands and len(datas) >= commands[0][1]:
                addr, beats = commands.pop(0)
                for i in range(beats):
                    data, strb = datas.pop(0)
                    if strb == 0xf:
                        memory[addr + 4*i] = data
                for _ in range(4):
                    yield
                yield dut.narrow.b.valid.eq(1)
                yield
                while not (yield dut.narrow.b.ready):
                    yield
                yield dut.narrow.b.valid.eq(0)
            yield

    dut = DUT()
    run_simulation(dut, [master(dut), monitor(dut), slave(dut)])
    print(f"{first[1]} bytes at {first[0]:#x}" + (", data one cycle before the address" if ahead else "") +
          (", after its response " if wait else ", then ") + f"{second[1]} bytes at {second[0]:#x}: {len(in_time)} of 2 responses")
    wrong = len(in_time) != 2
    for addr, size in [first, second] + later:
        for a in range(addr, addr + size, 4):
            if memory.get(a) != word(a):
                wrong = True
                print(f"  {a:#x} " + (f"holds the data of {memory[a] & 0xfff:#x}" if a in memory else "is not written"))
    return wrong

cases = [ # Cycles from the data to the address of the first write, cycles between the two writes, address and size of both.
    (1, 50, (0x100, 4), (0x208, 8)),
    (0,  0, (0x100, 4), (0x104, 4)),
    (0,  0, (0x208, 8), (0x214, 4)),
    (0,  0, (0x308, 4), (0x318, 8)),
]
print("{} of {} cases wrong".format(sum([run(*case) for case in cases]), len(cases)))
