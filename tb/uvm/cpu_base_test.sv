class cpu_base_test extends uvm_test;
	`uvm_component_utils(cpu_base_test)

	cpu_env env;
	virtual cpu_if vif;

	function new(string name, uvm_component parent);
		super.new(name, parent);
	endfunction 

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		env = cpu_env::type_id::create("env", this);
		if(!uvm_config_db#(virtual cpu_if)::get(this, "", "vif", vif))
			`uvm_fatal("NOVIF", "cpu_if not found in config_db")
	endfunction

	//to see what was build
	function void end_of_elaboration_phase(uvm_phase phase);
		uvm_top.print_topology();
	endfunction

	//run phase
	task run_phase(uvm_phase phase);
		imem_directed_seq seq;
		int retired = 0;
		int cycles = 0;
		phase.raise_objection(this);

		seq = imem_directed_seq::type_id::create("seq");
		seq.start(env.imem_agt.sqr);

		vif.rst <= 1'b1;
		repeat (5) @(posedge vif.clk);
		vif.rst <= 1'b0;

		while (!vif.halted && cycles < 1000) begin
			@(posedge vif.clk);
			cycles++;
			if (vif.retire_valid) begin
			retired++;
				`uvm_info("RETIRE", $sformatf("pc=0x%08h x%0d=%0d", vif.retire_pc, vif.retire_rd, 							vif.retire_rd_data), UVM_LOW)
			end
		end

		if(!vif.halted)
			`uvm_error("TIMEOUT", "core did not halt within 1000 cycles")
		`uvm_info("TEST", $sformatf("halted=%0b cause=0x%0h fault_pc=0x%08h retired=%0d cycles=%0d", vif.halted, 							vif.fault_cause, vif.fault_pc, retired, cycles), UVM_LOW)
		phase.drop_objection(this);
	endtask
endclass
















 	
