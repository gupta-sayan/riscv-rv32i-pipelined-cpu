//preloading
class dmem_item extends uvm_sequence_item;
	`uvm_object_utils(dmem_item)

	rand bit [31:0] addr;
	rand bit [31:0] data;

	function new(string name = "dmem_item");
		super.new(name);
	endfunction

	function string convert2string();
		return $sformatf("addr=0x%08h data=0x%08h", addr, data);
	endfunction

endclass

