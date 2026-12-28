// Random data in the 16 words that random loads and stores use
class dmem_random_seq extends uvm_sequence #(dmem_item);
	`uvm_object_utils(dmem_random_seq)

	function new(string name = "dmem_random_seq");
		super.new(name);
	endfunction

	task body();
		for (int i = 0; i < 16; i++) begin
			req = dmem_item::type_id::create("req");
			start_item(req);
			req.addr = 32'h0001_0000 + 4*i;
			req.data = $urandom;
			finish_item(req);
		end
	endtask
endclass
