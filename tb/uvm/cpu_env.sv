class cpu_env extends uvm_env;
	`uvm_component_utils(cpu_env)

	virtual cpu_if vif;
	imem_agent imem_agt;
	dmem_agent dmem_agt;
	retire_monitor mon;
	cpu_scoreboard scb;
	cpu_coverage cov;

	function new(string name, uvm_component parent);
		super.new(name, parent);
	endfunction

	//runs top down before sims
	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		imem_agt = imem_agent::type_id::create("imem_agt", this);
		dmem_agt = dmem_agent::type_id::create("dmem_agt", this);
		mon = retire_monitor::type_id::create("mon", this);
		scb = cpu_scoreboard::type_id::create("scb", this);
		cov = cpu_coverage::type_id::create("cov", this);
		if(!uvm_config_db#(virtual cpu_if)::get(this, "", "vif", vif))
			`uvm_fatal("NOVIF", "cpu_if not found in config_db")
	endfunction

	//runs bottom up after build: wire monitor -> scoreboard
	function void connect_phase(uvm_phase phase);
		super.connect_phase(phase);
		mon.ap.connect(scb.imp);
		mon.ap.connect(cov.analysis_export);
	endfunction
endclass
