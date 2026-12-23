# hfim-template-picorv32-baremetal-rtl

PicoRV32 (RV32I) bare metal on HFIM's RTL backend. The core is the Verilog
design itself, verilated by [hfim-sim-rtl](https://github.com/HI-REST/hfim-sim-rtl),
and each fault is one bit of one of its state elements (a flip-flop, or a word
of the register file: `fault: flop`), of an integer register (`fault: register`)
or of a word of the RAM (`fault: memory`) at one clock cycle. See the
[RTL backend](https://github.com/HI-REST/hfim/blob/main/docs/backends/rtl.md) page.

## What you need

- HFIM 1.25.0 or later (hfim-sim-rtl 0.8.0 needs it; the `flop`, `register` and `memory` families), and `riscv64-unknown-elf-gcc` with the `rv32i/ilp32`
  multilib on `PATH` (Debian's `gcc-riscv64-unknown-elf` has it).
- hfim-sdk 1.6 or later (it builds `--arch riscv32`).
- The simulator package hfim-sim-rtl 0.8.0, the one the openC906 template
  pins, so one `hfim sim install rtl@0.8.0` (and a Server's `hfim server
  update`) serves both. On PicoRV32 it gives the rows of 0.6.0 (memory
  faults, `cpuregs[N]` tagged `xN`): the seven reference campaigns of
  `sum`, 2,000 rows, equal in every column but the times (HFIM 1.25.2,
  native). `hfim init` installs it ([Install](#install)). In the docker form
  it downloads the release's prebuilt image; with `HFIM_RUNTIME=native` (as
  on a Server) it builds Verilator and the testbenches on the host, without
  root.

## Install

`hfim init` copies this template into a folder of its own and installs
the hfim-sim-rtl and hfim-sdk versions its `hfim.yaml` pins:

```sh
hfim init picorv32-baremetal-rtl       # copies the template, installs what it pins
cd picorv32-baremetal-rtl
hfim run campaigns/sum/flop.yaml
```

With `HFIM_RUNTIME=native` set, `hfim init` installs the native form.
`hfim setup` in the folder checks each pin and installs what is missing.
For a changed testbench or design, a developer installs a checkout of
hfim-sim-rtl instead: `hfim sim install --path <checkout>`.

## Run

```sh
hfim run campaigns/sum/flop.yaml           # 200 flips while it sums 32 integers (fault: flop)
hfim run campaigns/sum/gpr.yaml            # 200 flips in x1..x31 (fault: register)
hfim run campaigns/sum/memory_bss.yaml     # 200 flips in .bss, the word `result` (fault: memory)
hfim run campaigns/sum/memory_stack.yaml   # 200 flips in the live stack (section: .stack-live)
hfim run campaigns/sum_dmr/flop.yaml       # the same sum computed twice and compared
hfim run campaigns/sum_a/known_a.yaml      # four known faults on the standalone check's program
```

Each takes a few seconds on one worker (`flop.yaml`: 3.0 s native and 5.8 s
docker, 200 injections, build and golden included, local, hfim-sim-rtl 0.7.0):
one testbench runs fault after fault,
in one container in the docker form. `num_workers: 4` runs four testbenches at
a time with the same results. On a Server each injection is a job of its own,
with the same results again.

## Benchmarks

| Benchmark | What it does | Classes it shows |
|---|---|---|
| `sum` | adds 32 integers (155) into `result` | masked, sdc, crash, timeout |
| `sum_dmr` | the same sum twice; copies that disagree call `fim_exit(1)` | the four above and detected |
| `sum_a` | the assembly program of the first standalone check (a0 accumulator, t1 loop bound) | one known fault per class in `known_a.csv` |

Each marks its window with the hfim-sdk's `fim_init()` and `fim_exit()`. The
golden of `sum` takes 851 cycles, `fim_init` is fetched at cycle 63.

## The board

`board.yaml` names `hfim-rtl-picorv32`: PicoRV32 at YosysHQ commit ef203c2
with its default parameters, 128 KiB of RAM at 0x0 (where the core resets),
and the exit device `fim_exit()` writes at 0x100000. `startup/riscv32/` sets
the stack at the top of RAM (a 16 KiB reservation, `__stack_bottom` to
`__stack_top`), clears `.bss` and calls `main`.

## Campaign settings that differ from QEMU

- `fault: flop` (RTL only) with `target_elements` names the design's state
  elements: `all`, a register file (`cpuregs`), single elements (`reg_pc`,
  `cpuregs[10]`, `cpu_state`) or path globs (`"cpuregs[*]"`). The list is the
  package's `targets.json`. Up to HFIM 1.22 these campaigns were
  `target_types: [register]` with `target_registers`; the draw is the same.
- `fault: register` names `x1` to `x31` (or ABI names); the package tags
  `cpuregs[N]` with `xN`, and the rows name `xN`, as QEMU's do.
- `fault: memory` takes QEMU's window keys (`section`, `target_symbol`,
  `memory_start`/`memory_end`, `memory_access_size`, `bit_width`) on the
  testbench's RAM; PicoRV32 has no cache, so a read sees a fault from the
  next cycle.
- A seeded draw leaves out the targets that cannot change the outcome: the ones
  the design's parameters make dead (IRQ, PCPI, timer), and the register words
  and counters the golden never reads. `include_pruned_targets: true` draws
  from all of them, as hfim 1.19 did.
- The instant (`instruction_count`, and `cycle` from HFIM 1.22.0, in
  `injections.csv`) is a clock cycle from the release of reset.
- `hang_icount_factor` defaults to 10: a run past 10x the golden's cycles is `timeout`.
- `rtl_checkpoints` (default `true`): the golden also takes checkpoints of the
  whole state, each row starts from the last one before its cycle, and a bit
  flip whose state is the golden's again at a later checkpoint stops there. The
  rows are the ones a run from reset to the end gives; `rtl_checkpoints: false`
  runs every row from reset.
- `stuck_at_0`/`stuck_at_1` need `fault_persistence: permanent`; the bit is held
  from the start of the window (the first fetch of `fim_init`) to the end of
  the run, and the draw picks only the bit (HFIM 1.22.0; 1.21 drew a cycle).
- `results.txt` gives each outcome's interval (Wilson, 95%), and the rates
  over every chosen bit when the draw pruned some. `sampling:` (the adaptive
  stop) is refused on RTL.
