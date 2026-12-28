# Verification Status

The technology-independent RV32I RTL milestone was **conditionally accepted on November 5, 2026**. Out-of-context FPGA timing was later measured on a Spartan-7 XC7S50: 80 MHz for the accepted v1 RTL and 93 MHz for the timing-v2 RTL. Board-level and ASIC timing remain open. See [FPGA timing (F05)](#fpga-timing-f05).

This document summarizes recorded evidence. It distinguishes historical execution, later review reruns and work that has not been established.

## Accepted source baseline

The post-R01/T01 design baseline comprises 17 production RTL files and the integration testbench. The selected [portable manifest](verification/module17/lint_closure/fail_closed_runner/portable_manifest.json) contains their unchanged identities under `sources`; the additional JSON input is the technical lint evidence baseline. Its SHA-256 is:

```text
09f2d79a9b585759aaf7f03f90683f131f38db0675818205ba6bd2697e7aa1a4
```

The original frozen F01 manifest is a restricted historical identifier, not a runnable delivery dependency.

All 18 design/testbench hashes matched during the read-only preparation of this summary. That comparison is an integrity check, not a new simulation result.

The [TIMING-V2](CHANGE_PROPOSAL_TIMING_V2.md) change later modified `rtl/core/rv32i_core_top.sv` and `rtl/core/pipeline_regs.sv` (and the unit bench `tb/unit/tb_pipeline_regs.sv`). Those two RTL files no longer match the v1 manifest; the other 15 RTL files and the integration testbench are unchanged. The v1 identities above remain the record for the historical F01–F08 evidence.

The original architecture remains authoritative; the technical architecture is its companion restatement.

## Unit-level verification

Sixteen standalone benches are present under `tb/unit/`. The integrated core is tested separately.

Available standalone reports retain these scopes:

| Module | Recorded standalone scope |
|---|---|
| Hazard controller | PASS for binary combinational behavior, including an exhaustive binary-input sweep; strict lint passed in the recorded runs. |
| Fetch controller | Conditional standalone result with an A03 source baseline; integration obligations were recorded separately. |
| Pipeline registers | Functional verification and cross-configuration checks; trace-disabled lint uses explicitly scoped waivers. Historical and current-source fingerprints differ. |
| EX event mux | PASS for standalone binary behavior and strict lint; defensive simultaneous-source behavior is not a new architectural tie-break requirement. |
| Fault controller | PASS for standalone controller behavior and strict lint; CPU integration is a separate evidence scope. |
| Writeback/trace | Functional and cross-configuration verification with nine scoped external lint waivers; enabled RTL lint remained unwaived. |

Bench sources also exist for the other ten standalone modules. File presence alone is not a result, so this summary does not assign additional independent per-module signoff from the existence of those benches.

The later full-core acceptance does not rewrite old standalone results or turn scoped-waiver results into unwaived strict-lint passes.

## Full-core and directed verification

The original integration bench runs 12 scenarios in each static trace configuration. It uses synchronous instruction/data RAMs and checks register state, memory transactions, faults and retirement behavior.

The V01–V27 campaign covers instruction legality and execution, memory lanes and boundaries, forwarding, load-use control, redirects, terminal ordering, reset and trace-mode equivalence.

It contains 169 natural programs per trace configuration. Supplemental checks cover deliberately injected diagnostic conditions and additional reset phases.

### V23 accepted-fetch supplement

The original reset coverage did not demonstrate cancellation of an instruction fetch that had already been accepted.

The supplement observes an accepted synchronous read and matching live IF/ID slot, then applies reset before the next transfer. It checks flush, restart and absence of stale effects in both trace modes.

The recorded IV01 batch passed 38 case/configuration executions: 14 V23-related checks and 24 original integration checks.

## Later complete regression

The later recorded replay contains:

| Suite | Positive case/configuration checks |
|---|---:|
| Original integration | 24 |
| V01–V27 natural programs | 338 |
| V15 original A01 supplement | 2 |
| V23 original reset supplement | 10 |
| V23 accepted-fetch reset | 2 |
| D01 selector wrappers | 2 |
| D02 actual-generator injection epochs | 6 |
| F02 positive legal/injected wrappers | 30 |
| **Total** | **414** |

These checks ran across **70 positive simulations**. All recorded positive compiles and simulations exited zero.

There were also **ten expected-negative F02 simulations**. Each exited one with its designated property failure.

The 414 checks are not 414 unique instruction programs. They include repeated programs under assertion wrappers and aggregate supplemental cases.

## F01–F08 status

| Item | Current disposition and evidence scope |
|---|---|
| **F01** | **CLOSED** through approved-warning inventory acceptance. |
| **F02** | PASS for executable assertions, positive evaluation of all 24 property IDs and ten expected-negative checks. |
| **F03** | **CLOSED** under the accepted diagnostic synthesis disposition. |
| **F04** | PASS for generic synthesis and reported structural checks in both trace configurations. |
| **F05** | **MEASURED, out-of-context.** v1 meets 80 MHz; v2 (TIMING-V2) meets 93 MHz on Spartan-7. Board-level confirmation pending. |
| **F06** | PASS for the recorded complete engineering regression within its stated suite scope. |
| **F07** | PASS for historical source/evidence integrity and result reconciliation at its recorded checkpoints. |
| **F08** | PASS for reporting and package validation; not an additional correctness or timing certification. |

### Lint acceptance

| Configuration | Native exit | Warning occurrences |
|---|---:|---:|
| Core, trace disabled | 1 | 27 |
| Core, trace enabled | 1 | 5 |
| Bench, trace disabled | 1 | 49 |
| Bench, trace enabled | 1 | 27 |

The accepted inventory contains 108 occurrences across 50 primary diagnostic identities.

Acceptance compares complete diagnostic records and multiplicities under pinned source, tool, command and environment identities. It is not a warning-count-only check.

The runner validation recorded 35 cases: 31 rejection cases and four positive parser cases, covering 12 required negative-control families. These are separate from the ten F02 mutation simulations.

F01 is not warning-free lint. Native warnings and exit one remain visible.

PRE-PUSH-008F separately qualified the portable technical lint procedure: four matching configurations and 46 controls passing twice. This is new qualification, not a rerun or replacement of historical F01 acceptance.

The appended [portable qualification record](verification/module17/lint_closure/fail_closed_runner/TECHNICAL_LINT_VALIDATION.json) pins the new runner, manifest and suite. Its 41 rejection and five positive controls passed in each suite run; the four parser positives are distinct from the additional relocated-root positive.

### Assertion scope

All 24 property IDs, P0–P23, had positive evaluations. Five observation-mutation families were detected in both trace configurations.

Property evaluation counts are simulation observations, not formal proof or code/toggle coverage percentages. The negative tests do not exhaustively validate every checker predicate.

### Synthesis scope

Recorded Yosys 0.33 results:

| Trace | Generic cells | Generic sequential bits/cells |
|---|---:|---:|
| Disabled | 8,407 | 1,380 |
| Enabled | 8,799 | 1,884 |

The core’s external memory arrays were not synthesized as target RAM primitives. These counts are not FPGA utilization or ASIC area.

The original F04 run predates R01’s terminal-newline correction. It is not a newly executed synthesis result for the later source bytes.

## Later independent review reruns

A subsequent review recorded:

- Eight positive simulations containing 34 positive checks: integration, D01, D02 and accepted-fetch reset.
- Two mutation-2/P4 expected-negative checks.
- Four native lint diagnostic replays matching the saved inventories.

The lint replays relocated the output directory, so they were diagnostic reproductions rather than fresh acceptance of the complete frozen command/document contract.

That review also reconciled the saved full-regression records. It did not rerun all 414 positives, all ten mutations, the complete 35-case runner suite or Yosys synthesis.

No simulation, lint or synthesis was rerun while preparing these supporting document drafts.

## Preserved failures and corrections

Historical evidence retains:

- Subword-store oracle truncation correction.
- Redirect checking corrected for targets that terminate in ID.
- Accepted-fetch reset coverage deficiency and its supplement.
- Initial reset checking corrected to sample registered state after synchronous-reset updates.
- An F02 coverage-export failure corrected without changing assertion predicates.
- Original lint failures and rejected waiver approaches.

No confirmed functional RTL defect remained in the recorded final campaigns. This is a bounded observation, not proof that no defect exists.

## Remaining limitations

The evidence does not establish:

- Exhaustive instruction-encoding, operand or program coverage.
- Exhaustive reset-edge or X/Z behavior.
- Formal verification or netlist equivalence.
- Post-synthesis simulation.
- External ISA certification.
- ASIC implementation, board-level FPGA implementation or hardware testing.
- Board-level timing closure (current figures are out-of-context).

The simulation clock period is stimulus timing, not a hardware performance result.

FINAL-B01 remains APPROVED. Both named critical paths have now been measured out-of-context; board-level constraints and confirmation remain.

## FPGA timing (F05)

Vivado 2023.2, `xc7s50csga324-1`, out-of-context, both memories inferred as block RAM. Full method and analysis: [TIMING_ANALYSIS.md](TIMING_ANALYSIS.md).

| RTL | `TRACE_EN=0` met | `TRACE_EN=1` met | LUTs / FFs / block RAMs |
|---|---|---|---|
| v1 (accepted baseline) | 80.0 MHz (12.5 ns, WNS +0.120 ns) | 71.4 MHz (14 ns, WNS +0.140 ns) | 1,453 / 355 / 8 |
| v2 ([TIMING-V2](CHANGE_PROPOSAL_TIMING_V2.md)) | 93.0 MHz (10.75 ns, WNS +0.034 ns) | 83.3 MHz (12 ns, WNS +0.402 ns) | 1,460 / 356 / 8 |

Both architecture-named paths were confirmed as the limiters: v1 is limited by forwarded operand → address/range check → EX fault → kill; v2 by forwarded branch comparison → redirect qualification → fetch kill.

### TIMING-V2 verification

TIMING-V2 changes two RTL files and one unit bench. It was verified against the same suites as v1:

| Check | Result |
|---|---|
| Full regression replay, Icarus 12.0 | 414/414 positive, 10/10 expected-negative |
| 16 unit benches × 2 trace modes, Icarus 12.0 | 32/32 pass |
| `tb_pipeline_regs` and integration bench, Questa 2023.4 | 0 failures; PASS ALL × 2 |
| Verilator 5.020 `--Wall`, 4 configurations | Diagnostics identical to v1 |

`tb_pipeline_regs` now checks ID/EX payload only for valid slots (6,309,177 → 5,426,477 checks); see the change proposal. The accepted v1 source identities and the portable lint manifest are unchanged; the pinned runner rejects v2 sources by design.

## UVM testbench

A UVM 1.2 environment ([tb/uvm/README.md](../tb/uvm/README.md)) runs on the v2 RTL with `TRACE_EN=1` in Questa 2023.4. Reactive agents model the instruction and data memories; a monitor publishes every retirement; a scoreboard compares each one with `rv32i_model.sv`, a SystemVerilog port of the repository's Python reference model, and checks the final fault cause and PC.

| Check | Result |
|---|---|
| `cpu_base_test` | 4 retirements, 0 mismatches; ECALL halt at 0x10 matches; `UVM_ERROR : 0` |
| `cpu_loadstore_test` | 6 retirements, 0 mismatches; ECALL halt at 0x18 matches; stored word confirmed; `UVM_ERROR : 0` |
| `cpu_random_test`, seeds 1–100 | 18,809 retirements, 0 mismatches; 100 of 100 runs with `UVM_ERROR : 0` |
| Functional coverage, seeds 1–100 merged | 100%: 108 of 108 bins in 5 covergroups; the load-use `illegal_bins` was never hit |
| Injected model bug (ADD + 1), `cpu_base_test` | 4 of 4 retirements reported as mismatches; `UVM_ERROR : 4` |
| Injected RTL bug (MEM/WB forwarding to operand B disabled, in a copy) | Both directed tests pass; `cpu_random_test` seed 1 reports 19 mismatches in 191 retirements (run before AUIPC, JALR, FENCE and random endings were added) |
| `rv32i_model.sv` against the core, Verilator, outside UVM | 2 directed + 300 random programs matched; a broken shift caught in 39 of 50 programs |

Scope: two directed programs and constrained-random programs that use every RV32I instruction type and end in each of the nine fault causes. 100% functional coverage means every bin of the defined model was hit; it is not a proof of correctness. Code coverage has not been measured, and no defect in the unmodified RTL has been found by this environment. The riscv-arch-test suite is planned.

## Delivered evidence qualification

The PRE-PUSH-008C functional derivative is **PARTIAL**: five legacy-fingerprint entries refer to two unavailable older RTL identities (`rtl/core/pc_fetch.sv` and `rtl/core/pipeline_regs.sv`). The 18 accepted design/bench hashes and all 80 replay records reconcile. Those missing older bytes are historical dependencies, not inputs required by the current-source procedures below.

| Evidence group | Evidence | Manifest | Validation |
|---|---|---|---|
| Functional — PARTIAL | [Evidence](verification/module17/final_campaign/TECHNICAL_FUNCTIONAL_EVIDENCE.json) | [Manifest](verification/module17/final_campaign/TECHNICAL_FUNCTIONAL_MANIFEST.json) | [Validation](verification/module17/final_campaign/TECHNICAL_FUNCTIONAL_VALIDATION.json) |
| Historical lint — validated | [Evidence](verification/module17/lint_closure/fail_closed_runner/TECHNICAL_LINT_EVIDENCE.json) | [Manifest](verification/module17/lint_closure/fail_closed_runner/TECHNICAL_LINT_MANIFEST.json) | [Validation](verification/module17/lint_closure/fail_closed_runner/TECHNICAL_LINT_VALIDATION.json) |
| Implementation/integrity — validated | [Evidence](verification/module17/final_campaign/TECHNICAL_IMPLEMENTATION_EVIDENCE.json) | [Manifest](verification/module17/final_campaign/TECHNICAL_IMPLEMENTATION_MANIFEST.json) | [Validation](verification/module17/final_campaign/TECHNICAL_IMPLEMENTATION_VALIDATION.json) |

This presentation preserves the difference between historical results, later review reruns, PRE-PUSH-008B source-presentation validation and the separate portable lint qualification. No additional simulation, lint or synthesis is claimed by this documentation correction.

## Historical document compatibility

The current `docs/DECISIONS.md` differs from the document pinned by the original F01 contract. The saved acceptance remains historical evidence, but the unchanged runner is expected to reject the current document baseline.

Older status files still contain pending-acceptance language. Those snapshots predate the later conditional acceptance summarized here and are not rewritten.

See `EVIDENCE_INDEX.md` for original evidence locations and delivery restrictions, and `REPRODUCING.md` for execution boundaries.
