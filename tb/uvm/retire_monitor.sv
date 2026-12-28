// Watching the retirement trace abd broadcast

class retire_monitor extends uvm_monitor;
	`uvm_component_utils(retire_monitor)

	virtual cpu_if vif;
	uvm_analysis_port #(retire_item) ap;
	int unsigned count;
	int unsigned cycle;

	function new(string name, uvm_component parent);
		super.new(name, parent);
		ap = new("ap", this);
	endfunction

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		if(!uvm_config_db#(virtual cpu_if)::get(this, "", "vif", vif))
			`uvm_fatal("NOVIF", "cpu_if not found in config_db")
	endfunction

	task run_phase(uvm_phase phase);
		forever begin
			@(vif.mon_cb);
			cycle++;

			if (vif.mon_cb.retire_valid) begin
				retire_item t= retire_item::type_id::create("t");
				t.pc = vif.mon_cb.retire_pc;
				t.instr = vif.mon_cb.retire_instr;
				t.rd_we = vif.mon_cb.retire_rd_we;
				t.rd = vif.mon_cb.retire_rd;
				t.rd_data = vif.mon_cb.retire_rd_data;
				t.mem_valid = vif.mon_cb.retire_mem_valid;
				t.mem_write = vif.mon_cb.retire_mem_write;
				t.mem_addr = vif.mon_cb.retire_mem_addr;
				t.mem_wmask = vif.mon_cb.retire_mem_wmask;
				t.mem_wdata = vif.mon_cb.retire_mem_wdata;
				t.mem_rdata = vif.mon_cb.retire_mem_rdata;
				
				t.cycle = cycle;
				count++;
				`uvm_info("MON", t.convert2string(), UVM_MEDIUM)

				ap.write(t);
			end
		end
	endtask

endclass
