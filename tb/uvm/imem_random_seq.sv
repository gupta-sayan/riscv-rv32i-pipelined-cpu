// Random program: setup, random body, ECALL landing pad
class imem_random_seq extends uvm_sequence #(instr_item);
	`uvm_object_utils(imem_random_seq)

	int unsigned num_instr = 200;

	function new(string name = "imem_random_seq");
		super.new(name);
	endfunction

	// send one fixed instruction word
	task send_word(bit [31:0] word);
		req = instr_item::type_id::create("req");
		start_item(req);
		req.instr = word;
		finish_item(req);
	endtask

	task body();
		rand_instr_item r;

		// setup: x10 = 0x10000 (DMEM base), x1..x8 = random small values
		send_word(32'h0001_0537);
		for (int i = 1; i <= 8; i++) begin
			bit [11:0] v = $urandom;
			bit [4:0] rd = i;
			send_word({v, 5'd0, 3'd0, rd, 7'h13});
		end

		// random body
		repeat (num_instr) begin
			r = rand_instr_item::type_id::create("r");
			start_item(r);
			if (!r.randomize())
				`uvm_fatal("RAND", "rand_instr_item randomize failed")
			finish_item(r);
		end

		// a jump near the end can skip up to 3, so 4 ECALLs always catch it
		repeat (4) send_word(32'h0000_0073);
	endtask
endclass
