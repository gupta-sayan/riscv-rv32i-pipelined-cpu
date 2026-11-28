// Directed program

class imem_directed_seq extends uvm_sequence #(instr_item);

	`uvm_object_utils(imem_directed_seq)

	bit [31:0] program_words[$] = '{
		32'h00500093,
		32'h00308113,
		32'h002081B3,
		32'h40118233,
		32'h00000073
	};

	function new (string name = "imem_directed_seq");
		super.new(name);
	endfunction

	task body();
		foreach (program_words[i]) begin
			req = instr_item::type_id::create("req");
			start_item(req);
			req.instr = program_words[i];
			finish_item(req);
		end
	endtask
endclass

class imem_loadstore_seq extends imem_directed_seq;
	`uvm_object_utils(imem_loadstore_seq)

	function new(string name = "imem_loadstore_seq");
		super.new(name);
		program_words = '{
			32'h000102B7,   // 0x00  lui x5, 0x10
			32'h0002A303,   // 0x04  lw x6, 0(x5)
			32'h00130393,   // 0x08  addi x7, x6, 1
			32'h0072A223,   // 0x0C  sw x7, 4(x5)
			32'h00328403,   // 0x10  lb x8, 3(x5)
			32'h0042A483,   // 0x14  lw x9, 4(x5)
			32'h00000073    // 0x18  ecall
		};
	endfunction
endclass
