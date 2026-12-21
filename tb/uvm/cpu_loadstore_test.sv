//Overrides only WHAT runs and WHAT is checked.
class cpu_loadstore_test extends cpu_base_test;
	`uvm_component_utils(cpu_loadstore_test)

	function new (string name, uvm_component parent);
		super.new(name, parent);
	endfunction

	virtual task start_sequences();
		dmem_preload_seq dseq = dmem_preload_seq::type_id::create("dseq");
		imem_loadstore_seq iseq = imem_loadstore_seq::type_id::create("iseq");
		dseq.start(env.dmem_agt.sqr);
		iseq.start(env.imem_agt.sqr);
	endtask

	virtual function void check_results();
		bit [31:0] got;
		super.check_results();
		got = env.dmem_agt.drv.peek(32'h0001_0004);
		if (got !== 32'h1234_5679)
			`uvm_error("CHECK", $sformatf("DMEM[0x00010004] = 0x%08h, expected 0x12345679", got))
		else
			`uvm_info("CHECK", "store landed: DMEM[0x00010004] = 0x12345679", UVM_LOW)
		if (retired != 6)
			`uvm_error("CHECK", $sformatf("retired %0d instructions, expected 6", retired))
	endfunction
endclass
