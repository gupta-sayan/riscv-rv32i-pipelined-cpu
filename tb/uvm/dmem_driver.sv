//reactive slave-acts as dmem_sync.sv | read, write and index
class dmem_driver extends uvm_driver #(dmem_item);
	`uvm_component_utils(dmem_driver)

	virtual cpu_if vif;
	bit[31:0] mem [int unsigned]; //index (empty word is 0)

	function new(string name, uvm_component parent);
		super.new(name, parent);
	endfunction

	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		if (!uvm_config_db#(virtual cpu_if)::get(this, "", "vif", vif))
			`uvm_fatal("NOVIF", "cpu_if not found in config_db")
	endfunction

	function int unsigned index(bit [31:0] addr);
		return addr[13:2];
	endfunction

	//read without side effects and check final memory
	function bit[31:0] peek(bit [31:0] addr);
		return mem.exists(index(addr)) ? mem[index(addr)] : 32'h0;
	endfunction

	function void write_word(bit [31:0] addr, bit [3:0] wmask, bit[31:0] wdata);
		bit[31:0] w = peek(addr);
		for (int b = 0; b<4; b++)
			if (wmask[b]) w[8*b +: 8] = wdata[8*b +: 8];
		mem[index(addr)] = w;
		`uvm_info("DMEM", $sformatf("store [0x%08h] mask=%b -> 0x%08h", addr, wmask, w), UVM_MEDIUM)
	endfunction

	task run_phase(uvm_phase phase);
		fork
			load_preloads();
			serve_accesses();
		join
	endtask

	task load_preloads();
		forever begin
		seq_item_port.get_next_item(req);
		mem[index(req.addr)] = req.data;
		`uvm_info("DMEM", $sformatf("preload %s", req.convert2string()), UVM_HIGH)
		seq_item_port.item_done();
		end
	endtask

	task serve_accesses();
		vif.dmem_cb.dmem_rdata <= 32'h0;
		forever begin
			@(vif.dmem_cb);
			if (vif.dmem_cb.dmem_re)
				vif.dmem_cb.dmem_rdata <= peek(vif.dmem_cb.dmem_addr);
			if (vif.dmem_cb.dmem_we)
				write_word(vif.dmem_cb.dmem_addr, vif.dmem_cb.dmem_wmask, vif.dmem_cb.dmem_wdata);
		end
	endtask
endclass
