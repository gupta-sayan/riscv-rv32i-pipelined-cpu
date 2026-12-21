class cpu_base_test extends uvm_test;
	`uvm_component_utils(cpu_base_test)

	cpu_env env;
	virtual cpu_if vif;
	int retired;
	int cycles;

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

	//which sequence run
	virtual task start_sequences();
		imem_directed_seq seq = imem_directed_seq::type_id::create("seq");
		seq.start(env.imem_agt.sqr);
	endtask

	virtual function void check_results();
		if (!vif.halted)
			`uvm_error("CHECK", "core did not halt")
		else if (vif.fault_cause != 4'h4)
			`uvm_error("CHECK", $sformatf("expected ECALL halt (cause 0x4), got cause 0x%0h at pc 0x%08h", vif.fault_cause, vif.fault_pc))
		
		//monitor checking test cont
		if (env.mon.count != retired) 
			`uvm_error("CHECK", $sformatf("monitor saw %0d retirements, test counted %0d", env.mon.count, retired))
	endfunction

	//run phase
	task run_phase(uvm_phase phase);
		phase.raise_objection(this);
		start_sequences();
		env.scb.load_image(env.imem_agt.drv.mem, env.dmem_agt.drv.mem);

		vif.rst <= 1'b1;
		repeat (5) @(posedge vif.clk);
		vif.rst <= 1'b0;

		while (!vif.halted && cycles < 1000) begin
			@(posedge vif.clk);
			cycles++;
			if (vif.retire_valid) begin
				retired++;
				`uvm_info("RETIRE", $sformatf("pc=0x%08h %s%s", vif.retire_pc, vif.retire_rd_we ? $sformatf("x%0d=0x%08h ", vif.retire_rd, vif.retire_rd_data) : "", vif.retire_mem_valid ? $sformatf("%s [0x%08h]", vif.retire_mem_write ? "store" : "load", vif.retire_mem_addr) : ""), UVM_LOW)
			end
		end

		`uvm_info("TEST", $sformatf("halted=%0b cause=0x%0h fault_pc=0x%08h retired=%0d cycles=%0d", vif.halted, vif.fault_cause, vif.fault_pc, retired, cycles), UVM_LOW)
		check_results();
		phase.drop_objection(this);
	endtask
endclass
















 	
