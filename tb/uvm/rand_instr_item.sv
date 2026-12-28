// One random, legal RV32I instruction
typedef enum {K_ALU_REG, K_ALU_IMM, K_LUI, K_LOAD, K_STORE, K_BRANCH, K_JAL, K_AUIPC, K_JALR, K_FENCE} instr_kind_e;

class rand_instr_item extends instr_item;
	`uvm_object_utils(rand_instr_item)

	rand instr_kind_e kind;
	rand bit [4:0] rd, rs1, rs2;
	rand bit [2:0] f3;
	rand bit alt;
	rand bit [11:0] imm;
	rand bit [19:0] imm20;
	rand int unsigned skip;  // branch/JAL: instructions jumped over
	int unsigned index;

	// weights: more loads and ALU than jumps
	constraint c_kind {
		kind dist {K_ALU_REG := 30, K_ALU_IMM := 25, K_LUI := 5, K_LOAD := 18, K_STORE := 10, K_BRANCH := 9, K_JAL := 3, K_AUIPC := 4, K_JALR := 3, K_FENCE := 2};
	}

	// few registers -> many dependencies; x10 is the data pointer, never written
	constraint c_regs {
		rd inside {[0:8]};
		rs2 inside {[0:8]};
		if (kind inside {K_LOAD, K_STORE}) rs1 == 10;
		else if (kind == K_JALR) rs1 == 9;
		else rs1 inside {[0:8]};
	}

	constraint c_f3 {
		(kind == K_LOAD)   -> f3 inside {0, 1, 2, 4, 5};
		(kind == K_STORE)  -> f3 inside {0, 1, 2};
		(kind == K_BRANCH) -> f3 inside {0, 1, 4, 5, 6, 7};
	}

	constraint c_alt {
		alt -> ((kind == K_ALU_REG && f3 inside {0, 5}) ||
		        (kind == K_ALU_IMM && f3 == 5));
	}

	// loads/stores: 64-byte window, aligned to the access size
	constraint c_mem {
		if (kind inside {K_LOAD, K_STORE}) {
			imm < 64;
			(f3[1:0] == 1) -> imm[0] == 0;
			(f3[1:0] == 2) -> imm[1:0] == 0;
		}
	}

	// forward only, so every program ends
	constraint c_skip { skip inside {[0:3]}; }

	function new(string name = "rand_instr_item");
		super.new(name);
	endfunction

	// fields -> 32-bit instruction word
	function void post_randomize();
		bit [12:0] boff = (skip + 1) * 4;
		bit [20:0] joff = (skip + 1) * 4;
		bit [6:0] f7 = alt ? 7'h20 : 7'h00;
		bit [11:0] jimm = (index + 1 + skip) * 4 - 1024 + imm[0]; // target - x9

		case (kind)
			K_ALU_REG: instr = {f7, rs2, rs1, f3, rd, 7'h33};
			K_ALU_IMM: begin
				if (f3 inside {1, 5}) instr = {f7, imm[4:0], rs1, f3, rd, 7'h13};
				else instr = {imm, rs1, f3, rd, 7'h13};
			end
			K_LUI:    instr = {imm20, rd, 7'h37};
			K_LOAD:   instr = {imm, rs1, f3, rd, 7'h03};
			K_STORE:  instr = {imm[11:5], rs2, rs1, f3, imm[4:0], 7'h23};
			K_BRANCH: instr = {boff[12], boff[10:5], rs2, rs1, f3, boff[4:1], boff[11], 7'h63};
			K_JAL:    instr = {joff[20], joff[10:1], joff[11], joff[19:12], rd, 7'h6F};
			K_AUIPC:  instr = {imm20, rd, 7'h17};
			K_JALR:   instr = {jimm, rs1, 3'd0, rd, 7'h67};
			K_FENCE:  instr = 32'h0FF0_000F;
		endcase
	endfunction

	function string convert2string();
		return $sformatf("%s instr=0x%08h", kind.name(), instr);
	endfunction
endclass
