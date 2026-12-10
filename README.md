# Five-Stage Pipelined RISC-V Core

Educational Verilog implementation of a small, single-issue RV32I-style processor. It includes a five-stage pipeline (IF, ID, EX, MEM, WB), register forwarding, a load-use stall, branch/jump flushing, and internal instruction/data memories.

## Included files

- `riscv_pipeline_top.v` — top-level core and pipeline registers
- `alu.v` — arithmetic/logic unit
- `register_file.v` — 32 × 32-bit integer register file (x0 is hardwired to zero)
- `control_unit.v` — instruction decode/control signals
- `hazard_unit.v` — load-use stall and control-transfer flush logic
- `forwarding_unit.v` — EX-stage operand forwarding
- `tb_riscv_pipeline.v` — example testbench

## Supported instructions

A useful educational subset: ADD, SUB, AND, OR, XOR, SLT, ADDI, ANDI, ORI, LW, SW, BEQ, BNE, JAL, and LUI. This is not a formally verified or complete RISC-V implementation. There are no exceptions, interrupts, CSR instructions, or misaligned-access handling. Memory is word-addressed internally; LW/SW use byte offsets as in RV32I and require aligned addresses.

## Run with Icarus Verilog

From this directory:

```sh
iverilog -g2012 -o sim alu.v register_file.v control_unit.v hazard_unit.v forwarding_unit.v riscv_pipeline_top.v tb_riscv_pipeline.v
vvp sim
```

The testbench loads a small program into instruction memory and checks a few resulting registers. The top module exposes `clk` and active-high synchronous `reset` ports. Instruction memory can be initialized through hierarchical access in a testbench or replaced for your target platform.
