class cpu_scoreboard extends uvm_scoreboard;
	`uvm_component_utils(cpu_scoreboard)

	uvm_analysis_imp #(retire_item, cpu_scoreboard) imp;
	virtual cpu_if vif;
	rv32i_model model;
	bit loaded;
	int checked;
	int errors;

	function new(string name, uvm_component parent);
		super.new(name, parent);
	endfunction

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		imp = new("imp", this);
		model = new();
		if (!uvm_config_db#(virtual cpu_if)::get(this, "", "vif", vif))
			`uvm_fatal("NOVIF", "cpu_if not found in config_db")
	endfunction

	// calling by test once sequence has filled both memories 

	function void load_image(bit [31:0] imem_img [int unsigned], bit [31:0] dmem_img [int unsigned]);
		model.load(imem_img, dmem_img);
		loaded = 1;
	endfunction

// once per retierment 

	function void write(retire_item t);
		retire_item exp;
		bit [3:0] cause;

		if(!loaded) begin
			`uvm_error("SCB", "retirement seen before load_image()")
			return;
		end

		exp = retire_item::type_id::create("exp");
		cause = model.step(exp);
		checked++;

		if (cause != 4'h0) begin
			errors++;
			`uvm_error("SCB", $sformatf("DUT retired %s but model expected fault cause 0x%0h at pc 0x%08h", t.convert2string(), cause, model.pc))
		end

		else if (!same(t, exp)) begin
			errors++;
			`uvm_error("SCB", $sformatf("mismatch\n  dut: %s\n  exp: %s", t.convert2string(), exp.convert2string()))
		end
	endfunction

// field-by-field comparison, same rules as the core's retirement trace
	function bit same(retire_item d, retire_item e);
		
		if (d.pc != e.pc || d.instr != e.instr) return 0;
		if (d.rd_we != e.rd_we) return 0;
		if (e.rd_we && (d.rd != e.rd || d.rd_data != e.rd_data)) return 0;
		if (d.mem_valid != e.mem_valid) return 0;

		if (e.mem_valid) begin
			if (d.mem_write != e.mem_write || d.mem_addr != e.mem_addr) return 0;

			if (e.mem_write) begin
				if (d.mem_wmask != e.mem_wmask || d.mem_wdata != e.mem_wdata) return 0;
			end

			else if (d.mem_rdata != e.mem_rdata) return 0;
		end
		return 1;
	endfunction

// after the run: the next model step must be the fault the core halted on
	function void check_phase(uvm_phase phase);
		retire_item exp;
		bit [3:0] cause;
		super.check_phase(phase);
		if (!loaded) return;

		exp = retire_item::type_id::create("exp");
		cause = model.step(exp);

		if (!vif.halted)
			`uvm_error("SCB", "core never halted")
		else if (cause == 4'h0)
			`uvm_error("SCB", $sformatf("core halted, but model expected another retirement at pc 0x%08h", exp.pc))
		else if (cause != vif.fault_cause || model.pc != vif.fault_pc) begin
			errors++;
			`uvm_error("SCB", $sformatf("halt mismatch: dut cause 0x%0h pc 0x%08h, exp cause 0x%0h pc 0x%08h", vif.fault_cause, vif.fault_pc, cause, model.pc))
		end
		else
			`uvm_info("SCB", $sformatf("halt matches: cause 0x%0h at pc 0x%08h", cause, model.pc), UVM_LOW)
	endfunction

	function void report_phase(uvm_phase phase);
		`uvm_info("SCB", $sformatf("checked %0d retirements, %0d mismatches", checked, errors), UVM_LOW)
		if (model.note != "")
			`uvm_warning("SCB", model.note)
	endfunction
endclass
