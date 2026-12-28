# UVM testbench

A UVM 1.2 environment for the RV32I core. Two reactive agents play the instruction and data memories, a passive monitor turns every retired instruction into a transaction, and a scoreboard checks each one against an independent RV32I reference model, then checks that the run ended with the same fault cause and PC.

The existing benches under `tb/unit/` and `tb/integration/` are plain SystemVerilog. This environment adds a reusable, layered UVM structure on top of the same frozen v2 RTL, so programs can be swapped, made random and measured without touching the checking.

## Structure

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="uvm_env_dark.svg">
  <img alt="UVM environment: the IMEM and DMEM agents serve the core's fetches, loads and stores; the retirement monitor sends each retirement over an analysis port to the scoreboard, which checks it against the RV32I reference model, and to the coverage collector" src="uvm_env.svg">
</picture>

The two agents serve the core's fetches, loads and stores. The monitor turns each retirement into a transaction, the scoreboard checks it against the reference model, and the coverage collector records what was exercised. `tb_top` instantiates `rv32i_core_top` with `TRACE_EN=1` and `cpu_if`, whose clocking blocks (`imem_cb`, `dmem_cb`, `mon_cb`) give each component a fixed sampling point.

| File | Role |
|---|---|
| `cpu_if.sv` | Every DUT port; one clocking block each for the IMEM driver, DMEM driver and monitor |
| `tb_top.sv` | Instantiates the core and interface, publishes the interface through `config_db`, calls `run_test()` |
| `cpu_pkg.sv` | Package that includes every class below, in dependency order |
| `instr_item.sv`, `dmem_item.sv` | Stimulus items: one instruction word; one preloaded data word |
| `retire_item.sv` | One retired instruction: PC, instruction, rd write, and memory address/mask/data |
| `rand_instr_item.sv` | One constrained-random legal instruction; `post_randomize()` encodes the chosen fields into the 32-bit word |
| `imem_seq.sv` | `imem_directed_seq` (ALU program) and `imem_loadstore_seq` (load/store program) |
| `imem_random_seq.sv` | Random program: register setup, 200 random instructions, then one of nine endings chosen at random |
| `dmem_seq.sv` | `dmem_preload_seq`: data memory contents before reset is released |
| `dmem_random_seq.sv` | Random data in the 16 words that random loads and stores use |
| `imem_driver.sv`, `dmem_driver.sv` | Reactive memory slaves with the same one-cycle registered timing as the RTL memories; the DMEM driver applies byte masks and reads before writing |
| `imem_agent.sv`, `dmem_agent.sv` | Build the sequencer and driver and connect them |
| `retire_monitor.sv` | Passive; on `retire_valid` copies every trace field into a `retire_item` and broadcasts it |
| `rv32i_model.sv` | Instruction-level RV32I model in plain SystemVerilog (no UVM), ported from `docs/verification/module17/full_campaign/reference_models/rv32i.py`; returns the fault cause when an instruction must not retire |
| `cpu_scoreboard.sv` | Analysis imp; `write()` compares each retirement field by field, `check_phase()` checks the halt cause and PC |
| `cpu_env.sv` | Builds the agents, monitor, scoreboard and coverage collector; connects `mon.ap` to both |
| `cpu_base_test.sv` | Raises the objection, runs `start_sequences()`, loads the model, releases reset, waits for halt, runs `check_results()` |
| `cpu_loadstore_test.sv` | Overrides only `start_sequences()` and `check_results()` |
| `cpu_random_test.sv` | Picks the ending, starts the random sequences, and checks that the core halted with the requested cause |
| `cpu_coverage.sv` | Second subscriber on the monitor's analysis port; five covergroups, 108 bins |

### What the scoreboard compares

For every retirement: PC and instruction; rd write-enable, and rd and its data when set; memory valid; and for memory operations, write/read, address, and either the lane-shifted store mask and data or the raw 32-bit load word. After the run, the model's next step must be a fault whose cause and PC equal the core's `fault_cause` and `fault_pc`.

## Tests

| Test | Program | Checks |
|---|---|---|
| `cpu_base_test` | `addi`, `addi`, `add`, `sub`, `ecall` | Scoreboard on every retirement; halt on ECALL (cause 0x4); monitor count equals the test's count |
| `cpu_loadstore_test` | `lui`, `lw`, `addi`, `sw`, `lb`, `lw`, `ecall` with one preloaded word | All of the above, plus the stored word in data memory and 6 retirements |
| `cpu_random_test` | A different random program per `-sv_seed` | Scoreboard on every retirement; halt cause equals the one requested; monitor count equals the test's count |

### How the random programs are built

- **Legal by construction.** The solver picks the instruction kind, registers and immediate; the fields are then encoded. Randomizing the raw 32 bits would mostly give illegal instructions.
- **Many dependencies.** Destinations and most sources come from x0–x8, which exercises forwarding and load-use stalls.
- **Memory reuse.** x10 holds the data address and is never overwritten. Loads and stores share a 64-byte window, so loads often read earlier stores.
- **Guaranteed to end.** Branches, JAL and JALR jump forward over at most three instructions, and three NOPs catch a jump near the end. JALR uses x9 as a fixed base, so its target can be computed from the instruction's position.
- **Every way to halt.** The last instruction causes one of the nine fault causes: instruction access, illegal, EBREAK, ECALL, load or store misaligned, load or store access, or misaligned jump target.

### Functional coverage

| Covergroup | What it counts |
|---|---|
| `cg_instr` | Every opcode, load type and ALU operation |
| `cg_dep` | Where each source operand came from (EX/MEM forward, MEM/WB forward, WB-to-ID bypass, register file), for rs1 and rs2, from a load or another instruction |
| `cg_branch` | Each branch type, taken and not taken |
| `cg_mem` | Loads and stores of each size in each legal byte lane |
| `cg_halt` | Each of the nine fault causes |

The operand source is derived from the number of cycles between the two retirements (1, 2, 3, or more). A load result used one cycle later would mean a missed load-use stall, so that combination is an `illegal_bins`.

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

for S in $(seq 1 100); do
  vsim -c $UVM tb_top -sv_seed $S +UVM_TESTNAME=cpu_random_test -do "coverage save -onexit $S.ucdb; run -all; quit -f"
done
vcover merge merged.ucdb $(seq -f '%g.ucdb' 1 100)
vcover report -details -cvg merged.ucdb
```

A passing run ends with `[SCB] checked N retirements, 0 mismatches`, `[SCB] halt matches` and `UVM_ERROR : 0`. The same seed replays the same program. On a machine without the X11 libraries, use `vsim -batch` in place of `vsim -c`.

## Results

| Test | Retirements checked | Mismatches | Halt | `UVM_ERROR` |
|---|---:|---:|---|---:|
| `cpu_base_test` | 4 | 0 | cause 0x4 at 0x10, matches | 0 |
| `cpu_loadstore_test` | 6 | 0 | cause 0x4 at 0x18, matches | 0 |
| `cpu_random_test`, seeds 1–100 | 18,809 | 0 | all nine causes, matches in every run | 0 |

**The scoreboard can fail.** With the model's ADD deliberately changed to add 1, `cpu_base_test` reported 4 mismatches in 4 retirements (`UVM_ERROR : 4`), each printed with the core's and the model's values. The halt check still passed, as expected, since the change altered values and not control flow. With the model restored, both tests return to 0 mismatches.

**Random stimulus finds what the directed tests miss.** In a copy of the RTL, forwarding from MEM/WB to operand B was disabled. Both directed tests still passed, because neither needs that path. `cpu_random_test` with seed 1 reported 19 mismatches in 191 retirements. This run used the first version of the random program, before AUIPC, JALR, FENCE and the random endings were added.

**Coverage closure.** The first version of the random program reached 80.72% (97 of 108 bins) after 100 seeds. The 11 empty bins were AUIPC, JALR, FENCE and every fault cause except ECALL, which its constraints could not produce, so more seeds would not have helped. Extending the constraints and the program ending closed all 108 bins.

The model was also cross-checked against the core outside UVM, with Verilator, on 2 directed and 300 random programs of about 245 instructions each covering all five terminal events; all matched, and a deliberately broken shift was caught in 39 of 50 programs.

## Scope and next steps

Two directed tests and constrained-random programs drive the environment today. Functional coverage is 100% of the model defined in `cpu_coverage.sv`, which is not a proof of correctness. Code coverage is not measured, and no defect in the unmodified RTL has been found.

| Step | Work |
|---|---|
| 3.7 | riscv-arch-test RV32I compliance suite through the same environment |
