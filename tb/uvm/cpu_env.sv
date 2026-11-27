class cpu_env extends uvm_env;
	`uvm_component_utils(cpu_env)

	virtual cpu_if vif;

	function new(string name, uvm_component parent);
		super.new(name, parent);
	endfunction

	//runs top down before sims
	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		if(!uvm_config_db#(virtual cpu_if)::get(this, "", "vif", vif))
			`uvm_fatal("NOVIF", "cpu_if not found in config_db")
	endfunction
endclass
