// Reactive driver

class imem_driver extends uvm_driver #(instr_item);
	`uvm_component_utils(imem_driver)

	virtual cpu_if vif;
	bit [31:0] mem [int unsigned];
	int unsigned load_idx;

	function new(string name, uvm_component parent);
		super.new(name, parent);
	endfunction

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		if (!uvm_config_db#(virtual cpu_if)::get(this, "", "vif", vif))
			`uvm_fatal("NOVIF", "cpu_if not found in config_db")
	endfunction

	task run_phase(uvm_phase phase);
		fork
			load_program();
			serve_fetches();
		join
	endtask

	//pull itesm from sequencer
	task load_program();
		forever begin
			seq_item_port.get_next_item(req);
			mem[load_idx] = req.instr;
			`uvm_info("IMEM", $sformatf("load [0x%08h] %s", load_idx*4, req.convert2string()), UVM_HIGH)
			load_idx++;
			seq_item_port.item_done();
		end
	endtask

	//returning word at addr
	task serve_fetches();
		vif.imem_cb.imem_rdata <= 32'h0;
		forever begin
			@(vif.imem_cb);
			if(vif.imem_cb.imem_en) begin
				int unsigned idx = vif.imem_cb.imem_addr[31:2];
				vif.imem_cb.imem_rdata <= mem.exists(idx) ? mem[idx] : 32'h0;
			end
		end
	endtask
endclass


