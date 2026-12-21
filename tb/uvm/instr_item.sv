// One instruction word

class instr_item extends uvm_sequence_item;
	`uvm_object_utils(instr_item)

	rand bit [31:0] instr;

	function new(string name = "instr_item");
		super.new(name);
	endfunction

	function string convert2string();
		return $sformatf("instr=0x%08h", instr);
	endfunction

endclass

