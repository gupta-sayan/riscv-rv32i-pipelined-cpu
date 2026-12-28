class retire_item extends uvm_sequence_item;

	`uvm_object_utils(retire_item)

	bit [31:0] pc;
	bit [31:0] instr;
	bit rd_we;
	bit [4:0] rd;
	bit [31:0] rd_data;
	int unsigned cycle;
	bit mem_valid;
	bit mem_write;
	bit [31:0] mem_addr;
	bit [3:0] mem_wmask;
	bit [31:0] mem_wdata;
	bit [31:0] mem_rdata;

	function new(string name = "retire_item");
		super.new(name);
	endfunction

	function string convert2string();
		string s = $sformatf("pc=0x%08h instr=0x%08h", pc, instr);

		if(rd_we)
			s = {s, $sformatf(" x%0d=0x%08h", rd, rd_data)};
		if (mem_valid)
			s = {s, mem_write ? $sformatf(" store[0x%08h] mask=%b data=0x%08h", mem_addr, mem_wmask, mem_wdata) : $sformatf(" load[0x%08h] raw=0x%08h", mem_addr, mem_rdata)};

		return s;
	endfunction

endclass
