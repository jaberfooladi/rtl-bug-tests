// The format of the report as Verilator hands it to its runtime library: a left-justified column first, then %b, %h and %4s.
#include "verilated.h"

#include <cstdio>
#include <string>

double sc_time_stamp() { return 0; }  // the library asks the test bench for the time

int main() {
    std::string s = "ab", line;
    const IData a = 5;
    VL_SFORMAT_NX(line, std::string{"%-4s|%b|%h|%4s|"}, 4, 'S', &s, '#', 8, a, '#', 8, a, 'S', &s);
    const std::string want[4] = {"ab  ", "00000101", "05", "  ab"};
    int wrong = 0;
    std::size_t from = 0;
    for (const std::string& column : want) {
        const std::size_t bar = line.find('|', from);
        const std::string got = line.substr(from, bar - from);
        from = bar + 1;
        std::printf("  printed [%s], expected [%s]\n", got.c_str(), column.c_str());
        wrong += got != column;
    }
    std::printf("%d of 4 columns wrong\n", wrong);
    return 0;
}
