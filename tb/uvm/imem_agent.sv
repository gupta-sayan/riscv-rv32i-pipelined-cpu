//Builds them and conects
class imem_agent extends uvm_agent;

	`uvm_component_utils(imem_agent)

	uvm_sequencer #(instr_item) sqr;
	imem_driver drv;

	function new(string name, uvm_component parent);
		super.new(name, parent);
	endfunction
	//building
	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		sqr = uvm_sequencer#(instr_item)::type_id::create("sqr", this);
		drv = imem_driver::type_id::create("drv", this);
	endfunction
	//connecting
	function void connect_phase(uvm_phase phase);
		drv.seq_item_port.connect(sqr.seq_item_export);
	endfunction
endclass
