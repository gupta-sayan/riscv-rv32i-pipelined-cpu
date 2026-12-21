//preload data
class dmem_preload_seq extends uvm_sequence #(dmem_item);
	`uvm_object_utils(dmem_preload_seq)

	bit [31:0] preload_addr[$] = '{32'h0001_0000};
	bit [31:0] preload_data[$] = '{32'h1234_5678};

	function new(string name = "dmem_preload_seq");
		super.new(name);
	endfunction

	task body();
		foreach (preload_addr[i]) begin
			req = dmem_item::type_id::create("req");
			start_item(req);
			req.addr = preload_addr[i];
			req.data = preload_data[i];
			finish_item(req);
		end
	endtask
endclass
