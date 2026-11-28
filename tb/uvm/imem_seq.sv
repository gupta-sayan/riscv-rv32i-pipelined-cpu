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
