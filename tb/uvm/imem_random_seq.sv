// Random program: setup, random body, ECALL landing pad
class imem_random_seq extends uvm_sequence #(instr_item);
	`uvm_object_utils(imem_random_seq)

	int unsigned num_instr = 200;
	
	int unsigned idx;
	
	bit [3:0] end_cause = 4;

	function new(string name = "imem_random_seq");
		super.new(name);
	endfunction

	// send one fixed instruction word
	task send_word(bit [31:0] word);
		req = instr_item::type_id::create("req");
		start_item(req);
		req.instr = word;
		finish_item(req);
		idx++;
	endtask
	
	// the instruction that causes each halt
	function bit [31:0] end_word();
		case (end_cause)
			1: return 32'h0005_0067;        // jalr x0, 0(x10)
			2: return 32'hFFFF_FFFF;        // illegal 
			3: return 32'h0010_0073;        // ebreak
			5: return 32'h0025_2083;        // lw x1, 2(x10): misaligned
			6: return 32'h0000_2083;        // lw x1, 0(x0): outside DMEM
			7: return 32'h0015_2123;        // sw x1, 2(x10): misaligned
			8: return 32'h0010_2023;        // sw x1, 0(x0): outside DMEM
			9: return 32'h0020_006F;        // jal x0, +2: misaligned target
			default: return 32'h0000_0073;  // ecall
		endcase
	endfunction

	task body();
		rand_instr_item r;

		// setup: x10 = 0x10000 (DMEM base), x1..x8 = random small values
		send_word(32'h0001_0537);
		send_word(32'h4000_0493);
		for (int i = 1; i <= 8; i++) begin
			bit [11:0] v = $urandom;
			bit [4:0] rd = i;
			send_word({v, 5'd0, 3'd0, rd, 7'h13});
		end

		// random body
		repeat (num_instr) begin
			r = rand_instr_item::type_id::create("r");
			start_item(r);
			r.index = idx;
			if (!r.randomize())
				`uvm_fatal("RAND", "rand_instr_item randomize failed")
			finish_item(r);
			idx++;
		end

		
		repeat (3) send_word(32'h0000_0013);
		send_word(end_word());
	endtask
endclass
