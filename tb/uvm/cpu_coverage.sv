// Functional coverage: which instructions, dependencies, branches, accesses and halts were exercised
class cpu_coverage extends uvm_subscriber #(retire_item);
	`uvm_component_utils(cpu_coverage)

	virtual cpu_if vif;

	// pipeline history
	int unsigned wr_cycle[32];   // cycle in which each register was last written
	bit wr_valid[32];
	bit wr_load[32];             // that writer was a load
	bit prev_branch;
	bit [2:0] prev_f3;
	int unsigned prev_cycle;

	// every instruction type
	covergroup cg_instr with function sample(bit [31:0] i);
		cp_opcode: coverpoint i[6:0] {
			bins lui = {7'h37};    bins auipc = {7'h17};  bins jal = {7'h6F};
			bins jalr = {7'h67};   bins branch = {7'h63}; bins load = {7'h03};
			bins store = {7'h23};  bins alu_imm = {7'h13}; bins alu_reg = {7'h33};
			bins fence = {7'h0F};
		}
		cp_load: coverpoint i[14:12] iff (i[6:0] == 7'h03) {
			bins lb = {0}; bins lh = {1}; bins lw = {2}; bins lbu = {4}; bins lhu = {5};
		}
		cp_alu_imm: coverpoint {i[30] & (i[14:12] == 3'd5), i[14:12]} iff (i[6:0] == 7'h13) {
			bins addi = {0}; bins slli = {1}; bins slti = {2}; bins sltiu = {3}; bins xori = {4};
			bins srli = {5}; bins ori = {6};  bins andi = {7}; bins srai = {13};
		}
		cp_alu_reg: coverpoint {i[30], i[14:12]} iff (i[6:0] == 7'h33) {
			bins add = {0}; bins sll = {1}; bins slt = {2}; bins sltu = {3}; bins xor_ = {4};
			bins srl = {5}; bins or_ = {6}; bins and_ = {7}; bins sub = {8}; bins sra = {13};
		}
	endgroup

	// where each source operand came from
	covergroup cg_dep with function sample(bit is_rs2, int unsigned gap, bit from_load);
		cp_operand: coverpoint is_rs2 { bins rs1 = {0}; bins rs2 = {1}; }
		cp_path: coverpoint gap {
			bins fwd_exmem = {1}; bins fwd_memwb = {2}; bins wb_bypass = {3}; bins regfile = {[4:$]};
		}
		cp_producer: coverpoint from_load { bins other = {0}; bins load = {1}; }
		x_dep: cross cp_operand, cp_path, cp_producer {
			// a load result can't be ready one cycle later: this would mean a missed stall
			illegal_bins no_stall = binsof(cp_path.fwd_exmem) && binsof(cp_producer.load);
		}
	endgroup

	// each branch type, taken and not taken
	covergroup cg_branch with function sample(bit [2:0] f3, bit taken);
		cp_type: coverpoint f3 {
			bins beq = {0}; bins bne = {1}; bins blt = {4}; bins bge = {5}; bins bltu = {6}; bins bgeu = {7};
		}
		cp_taken: coverpoint taken { bins not_taken = {0}; bins taken = {1}; }
		x_branch: cross cp_type, cp_taken;
	endgroup

	// each access size in each byte lane
	covergroup cg_mem with function sample(bit store, bit [1:0] size, bit [1:0] lane);
		cp_dir: coverpoint store { bins load = {0}; bins store = {1}; }
		cp_size: coverpoint size { bins b = {0}; bins h = {1}; bins w = {2}; }
		cp_lane: coverpoint lane { bins lane[] = {[0:3]}; }
		x_mem: cross cp_dir, cp_size, cp_lane {
			ignore_bins bad_h = binsof(cp_size.h) && binsof(cp_lane) intersect {1, 3};
			ignore_bins bad_w = binsof(cp_size.w) && binsof(cp_lane) intersect {1, 2, 3};
		}
	endgroup

	// how the program ended
	covergroup cg_halt with function sample(bit [3:0] cause);
		cp_cause: coverpoint cause {
			bins instr_access = {1};     bins illegal = {2};          bins ebreak = {3};
			bins ecall = {4};            bins load_misaligned = {5};  bins load_access = {6};
			bins store_misaligned = {7}; bins store_access = {8};     bins instr_misaligned = {9};
		}
	endgroup

	function new(string name, uvm_component parent);
		super.new(name, parent);
		cg_instr = new();
		cg_dep = new();
		cg_branch = new();
		cg_mem = new();
		cg_halt = new();
	endfunction

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		if (!uvm_config_db#(virtual cpu_if)::get(this, "", "vif", vif))
			`uvm_fatal("NOVIF", "cpu_if not found in config_db")
	endfunction

	function void sample_operand(bit is_rs2, bit [4:0] r, int unsigned cycle);
		if (r != 0 && wr_valid[r])
			cg_dep.sample(is_rs2, cycle - wr_cycle[r], wr_load[r]);
	endfunction

	// called once per retirement, by mon.ap.write()
	function void write(retire_item t);
		bit [6:0] op = t.instr[6:0];

		cg_instr.sample(t.instr);

		// a taken branch leaves 2 bubbles, so the next instruction retires 3 cycles later
		if (prev_branch)
			cg_branch.sample(prev_f3, (t.cycle - prev_cycle) == 3);

		if (op inside {7'h13, 7'h33, 7'h03, 7'h23, 7'h63, 7'h67})
			sample_operand(0, t.instr[19:15], t.cycle);
		if (op inside {7'h33, 7'h23, 7'h63})
			sample_operand(1, t.instr[24:20], t.cycle);

		if (t.mem_valid)
			cg_mem.sample(t.mem_write, t.instr[13:12], t.mem_addr[1:0]);

		if (t.rd_we) begin
			wr_cycle[t.rd] = t.cycle;
			wr_valid[t.rd] = 1;
			wr_load[t.rd] = (op == 7'h03);
		end
		prev_branch = (op == 7'h63);
		prev_f3 = t.instr[14:12];
		prev_cycle = t.cycle;
	endfunction

	function void extract_phase(uvm_phase phase);
		super.extract_phase(phase);
		if (vif.halted) cg_halt.sample(vif.fault_cause);
	endfunction

	function void report_phase(uvm_phase phase);
		`uvm_info("COV", $sformatf("instr %.1f%%  dep %.1f%%  branch %.1f%%  mem %.1f%%  halt %.1f%%",
			cg_instr.get_coverage(), cg_dep.get_coverage(), cg_branch.get_coverage(),
			cg_mem.get_coverage(), cg_halt.get_coverage()), UVM_LOW)
	endfunction
endclass
