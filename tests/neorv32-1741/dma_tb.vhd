-- DMA of neorv32: transfer B is programmed while transfer A is still running.
-- The DMA block alone, used like by the library functions neorv32_dma_program() and neorv32_dma_start(). Transfer A copies 1 to 24 words,
-- transfer B always 4. The report has a C program that does the same on the whole processor.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
library neorv32;
use neorv32.neorv32_package.all;

entity dma_tb is
end entity;

architecture sim of dma_tb is

  constant ctrl_c  : std_ulogic_vector(31 downto 0) := x"FFED0000"; -- control register
  constant desc_c  : std_ulogic_vector(31 downto 0) := x"FFED0004"; -- descriptor FIFO, three words for one transfer
  constant words_c : unsigned(31 downto 0) := x"F0000000";          -- configuration: both addresses go up in words
  constant gap_c   : natural := 16;                                 -- clocks that the software needs from one word to the next

  type memory_t is array (0 to 127) of std_ulogic_vector(31 downto 0);
  signal memory           : memory_t; -- word 0: source of A, 24: destination of A, 48: source of B, 64: destination of B
  signal clk, rstn        : std_ulogic := '0';
  signal load, stop       : boolean := false;
  signal cpu_req, dma_req : bus_req_t := req_terminate_c;
  signal cpu_rsp, dma_rsp : bus_rsp_t := rsp_terminate_c;

  -- what is in word i at the start
  function mark(i : natural) return std_ulogic_vector is
  begin
    return std_ulogic_vector(x"C0DE0000" + to_unsigned(i, 32));
  end function;

begin

  clk <= not clk after 5 ns when not stop;

  dut: entity neorv32.neorv32_dma
    port map (clk_i => clk, rstn_i => rstn, bus_req_i => cpu_req, bus_rsp_o => cpu_rsp, dma_req_o => dma_req, dma_rsp_i => dma_rsp, irq_o => open);

  -- memory at 0x80000000, like the data memory of the processor; answers in the next clock
  process (clk)
    variable i : natural;
  begin
    if rising_edge(clk) then
      dma_rsp <= rsp_terminate_c;
      i := to_integer(unsigned(dma_req.addr(8 downto 2)));
      if load then
        for k in memory'range loop
          memory(k) <= mark(k);
        end loop;
      elsif dma_req.stb = '1' then
        dma_rsp.ack <= '1';
        if dma_req.rw = '1' then
          for b in 0 to 3 loop
            if dma_req.ben(b) = '1' then
              memory(i)(8*b+7 downto 8*b) <= dma_req.data(8*b+7 downto 8*b);
            end if;
          end loop;
        else
          dma_rsp.data <= memory(i);
        end if;
      end if;
    end if;
  end process;

  -- the software
  process
    variable status : std_ulogic_vector(31 downto 0);
    variable from, wrong, bad : natural := 0;

    procedure say(text : string) is
    begin
      write(output, text & LF);
    end procedure;

    procedure access_bus(write : std_ulogic; addr, data : std_ulogic_vector(31 downto 0)) is
    begin
      wait until falling_edge(clk);
      cpu_req.stb  <= '1';
      cpu_req.rw   <= write;
      cpu_req.addr <= addr;
      cpu_req.data <= data;
      cpu_req.ben  <= "1111";
      wait until falling_edge(clk);
      cpu_req.stb <= '0';
      while cpu_rsp.ack = '0' loop
        wait until falling_edge(clk);
      end loop;
      status := cpu_rsp.data;
    end procedure;

    -- one word of a descriptor, as soon as the FIFO has space
    procedure descriptor(data : std_ulogic_vector(31 downto 0)) is
    begin
      for i in 1 to gap_c loop
        wait until falling_edge(clk);
      end loop;
      loop
        access_bus('0', ctrl_c, x"00000000");
        exit when status(28) = '0'; -- not full
      end loop;
      access_bus('1', desc_c, data);
    end procedure;

    procedure program(source, destination, words : natural) is
    begin
      descriptor(std_ulogic_vector(x"80000000" + to_unsigned(4*source, 32)));
      descriptor(std_ulogic_vector(x"80000000" + to_unsigned(4*destination, 32)));
      descriptor(std_ulogic_vector(words_c + words));
    end procedure;

    -- Fills the memory, starts transfer A, programs transfer B after A or while A runs. Then every word of the memory is compared.
    procedure test(len : natural; while_a_runs : boolean) is
    begin
      load <= true;
      wait until falling_edge(clk);
      wait until falling_edge(clk);
      load <= false;
      program(0, 24, len);                    -- A
      access_bus('1', ctrl_c, x"00000003");   -- start
      loop
        access_bus('0', ctrl_c, x"00000000");
        exit when while_a_runs or (status(31) = '0');
      end loop;
      program(48, 64, 4);                     -- B
      access_bus('0', ctrl_c, x"00000000");
      if status(31) = '0' then                -- A was done before B was there
        access_bus('1', ctrl_c, x"00000003");
      end if;
      for i in 1 to 500 loop
        access_bus('0', ctrl_c, x"00000000");
        exit when status(31) = '0';           -- not busy any more
      end loop;
      wait for 100 ns;

      wrong := 0;
      for i in memory'range loop
        from := i;
        if (i >= 24) and (i < 24 + len) then from := i - 24; end if;
        if (i >= 64) and (i < 64 + 4)   then from := i - 16; end if;
        if memory(i) /= mark(from) then wrong := wrong + 1; end if;
      end loop;
    end procedure;

  begin
    for len in 1 to 24 loop
      rstn <= '0';
      wait for 40 ns;
      rstn <= '1';
      access_bus('1', ctrl_c, x"00000001");   -- enable
      test(len, false);
      if (wrong > 0) or (status(31) = '1') then
        say("A of " & integer'image(len) & " words, B after A: " & integer'image(wrong) & " words of the memory are wrong");
      end if;
      test(len, true);
      if (wrong > 0) or (status(31) = '1') then
        bad := bad + 1;
        say("A of " & integer'image(len) & " words, B while A runs: " & integer'image(wrong) & " words of the memory are wrong");
        if status(31) = '1' then say("  and the DMA stays busy"); end if;
      end if;
    end loop;
    say(integer'image(bad) & " of 24 lengths go wrong");
    stop <= true;
    wait;
  end process;

end architecture;
