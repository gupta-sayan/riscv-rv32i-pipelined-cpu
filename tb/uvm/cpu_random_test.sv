// Random program; the scoreboard does the checking
class cpu_random_test extends cpu_base_test;
	`uvm_component_utils(cpu_random_test)

	function new(string name, uvm_component parent);
		super.new(name, parent);
	endfunction

	virtual task start_sequences();
		dmem_random_seq dseq = dmem_random_seq::type_id::create("dseq");
		imem_random_seq iseq = imem_random_seq::type_id::create("iseq");
		dseq.start(env.dmem_agt.sqr);
		iseq.start(env.imem_agt.sqr);
	endtask
endclass
