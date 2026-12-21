# UVM testbench

A UVM 1.2 environment for the RV32I core. Two reactive agents play the instruction and data memories, a passive monitor turns every retired instruction into a transaction, and a scoreboard checks each one against an independent RV32I reference model, then checks that the run ended with the same fault cause and PC.

The existing benches under `tb/unit/` and `tb/integration/` are plain SystemVerilog. This environment adds a reusable, layered UVM structure on top of the same frozen v2 RTL, so programs can be swapped, made random and measured without touching the checking.

## Structure

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="uvm_env_dark.svg">
  <img alt="UVM environment: the IMEM and DMEM agents serve the core's fetches, loads and stores; the retirement monitor sends each retirement over an analysis port to the scoreboard, which checks it against the RV32I reference model" src="uvm_env.svg">
</picture>

The two agents serve the core's fetches, loads and stores. The monitor turns each retirement into a transaction, and the scoreboard checks it against the reference model. `tb_top` instantiates `rv32i_core_top` with `TRACE_EN=1` and `cpu_if`, whose clocking blocks (`imem_cb`, `dmem_cb`, `mon_cb`) give each component a fixed sampling point.

| File | Role |
|---|---|
| `cpu_if.sv` | Every DUT port; one clocking block each for the IMEM driver, DMEM driver and monitor |
| `tb_top.sv` | Instantiates the core and interface, publishes the interface through `config_db`, calls `run_test()` |
| `cpu_pkg.sv` | Package that includes every class below, in dependency order |
| `instr_item.sv`, `dmem_item.sv` | Stimulus items: one instruction word; one preloaded data word |
| `retire_item.sv` | One retired instruction: PC, instruction, rd write, and memory address/mask/data |
| `imem_seq.sv` | `imem_directed_seq` (ALU program) and `imem_loadstore_seq` (load/store program) |
| `dmem_seq.sv` | `dmem_preload_seq`: data memory contents before reset is released |
| `imem_driver.sv`, `dmem_driver.sv` | Reactive memory slaves with the same one-cycle registered timing as the RTL memories; the DMEM driver applies byte masks and reads before writing |
| `imem_agent.sv`, `dmem_agent.sv` | Build the sequencer and driver and connect them |
| `retire_monitor.sv` | Passive; on `retire_valid` copies every trace field into a `retire_item` and broadcasts it |
| `rv32i_model.sv` | Instruction-level RV32I model in plain SystemVerilog (no UVM), ported from `docs/verification/module17/full_campaign/reference_models/rv32i.py`; returns the fault cause when an instruction must not retire |
| `cpu_scoreboard.sv` | Analysis imp; `write()` compares each retirement field by field, `check_phase()` checks the halt cause and PC |
| `cpu_env.sv` | Builds the agents, monitor and scoreboard; connects `mon.ap` to `scb.imp` |
| `cpu_base_test.sv` | Raises the objection, runs `start_sequences()`, loads the model, releases reset, waits for halt, runs `check_results()` |
| `cpu_loadstore_test.sv` | Overrides only `start_sequences()` and `check_results()` |

### What the scoreboard compares

For every retirement: PC and instruction; rd write-enable, and rd and its data when set; memory valid; and for memory operations, write/read, address, and either the lane-shifted store mask and data or the raw 32-bit load word. After the run, the model's next step must be a fault whose cause and PC equal the core's `fault_cause` and `fault_pc`.

## Tests

| Test | Program | Checks |
|---|---|---|
| `cpu_base_test` | `addi`, `addi`, `add`, `sub`, `ecall` | Scoreboard on every retirement; halt on ECALL (cause 0x4); monitor count equals the test's count |
| `cpu_loadstore_test` | `lui`, `lw`, `addi`, `sw`, `lb`, `lw`, `ecall` with one preloaded word | All of the above, plus the stored word in data memory and 6 retirements |

## Running

Questa 2023.4 with its bundled UVM 1.2 (the default library is 1.1d, so 1.2 is selected explicitly). Run from a scratch directory outside the repository; `R` is the repository root.

```bash
R=/path/to/riscv-rv32i-pipelined-cpu
Q=$(dirname $(which vsim))/..
UVM="-L $Q/uvm-1.2 +incdir+$Q/verilog_src/uvm-1.2/src"

vlog -sv $UVM +incdir+$R/tb/uvm $(find $R/rtl -name '*.sv' | sort) \
     $R/tb/uvm/cpu_if.sv $R/tb/uvm/cpu_pkg.sv $R/tb/uvm/tb_top.sv

for T in cpu_base_test cpu_loadstore_test; do
  vsim -c $UVM tb_top +UVM_TESTNAME=$T -do "run -all; quit -f"
done
```

A passing run ends with `[SCB] checked N retirements, 0 mismatches`, `[SCB] halt matches` and `UVM_ERROR : 0`.

## Results

| Test | Retirements checked | Mismatches | Halt | `UVM_ERROR` |
|---|---:|---:|---|---:|
| `cpu_base_test` | 4 | 0 | cause 0x4 at 0x10, matches | 0 |
| `cpu_loadstore_test` | 6 | 0 | cause 0x4 at 0x18, matches | 0 |

**The scoreboard can fail.** With the model's ADD deliberately changed to add 1, `cpu_base_test` reported 4 mismatches in 4 retirements (`UVM_ERROR : 4`), each printed with the core's and the model's values. The halt check still passed, as expected, since the change altered values and not control flow. With the model restored, both tests return to 0 mismatches.

The model was also cross-checked against the core outside UVM, with Verilator, on 2 directed and 300 random programs of about 245 instructions each covering all five terminal events; all matched, and a deliberately broken shift was caught in 39 of 50 programs.

## Scope and next steps

Two directed tests drive the environment today. No RTL defect has been found by it, and no coverage is measured yet.

| Step | Work |
|---|---|
| 3.5 | Constrained-random program sequences aimed at forwarding, load-use, branches and faults |
| 3.6 | Functional coverage (covergroups on instruction × hazard × forwarding path) and a coverage report |
| 3.7 | riscv-arch-test RV32I compliance suite through the same environment |
