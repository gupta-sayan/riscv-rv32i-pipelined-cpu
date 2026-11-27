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
		int retired = 0;
		phase.raise_objection(this);

		vif.rst <= 1'b1;
		repeat (5) @(posedge vif.clk);
		vif.rst <= 1'b0;

		repeat (50) begin
			@(posedge vif.clk);
			if (vif.retire_valid)
				retired++;
		end
		
		`uvm_info("TEST", $sformatf("50 cycles after reset: retired=%0d halted=%0b",
		                            retired, vif.halted), UVM_LOW)
		phase.drop_objection(this);
	endtask

endclass
















 	
