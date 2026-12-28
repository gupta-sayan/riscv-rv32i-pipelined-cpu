// Random program with a random ending; the scoreboard checks every instruction
class cpu_random_test extends cpu_base_test;
	`uvm_component_utils(cpu_random_test)

	imem_random_seq iseq;

	function new(string name, uvm_component parent);
		super.new(name, parent);
	endfunction

	virtual task start_sequences();
		dmem_random_seq dseq = dmem_random_seq::type_id::create("dseq");
		iseq = imem_random_seq::type_id::create("iseq");
		iseq.end_cause = $urandom_range(9, 1);
		dseq.start(env.dmem_agt.sqr);
		iseq.start(env.imem_agt.sqr);
	endtask

	// not calling super
	virtual function void check_results();
		if (!vif.halted)
			`uvm_error("CHECK", "core did not halt")
		else if (vif.fault_cause != iseq.end_cause)
			`uvm_error("CHECK", $sformatf("expected cause 0x%0h, got 0x%0h at pc 0x%08h", iseq.end_cause, vif.fault_cause, vif.fault_pc))
		if (env.mon.count != retired)
			`uvm_error("CHECK", $sformatf("monitor saw %0d retirements, test counted %0d", env.mon.count, retired))
	endfunction
endclass
