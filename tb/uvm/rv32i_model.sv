class rv32i_model;

	bit [31:0] pc;
	bit [31:0] regs [32];
	bit reg_init [32];
	bit [31:0] imem [int unsigned];
	bit [31:0] dmem [int unsigned];
	string note;

	function void load(bit [31:0] imem_img [int unsigned], bit [31:0] dmem_img [int unsigned]);

		imem = imem_img;
		dmem = dmem_img;
		pc = 32'h0;
		note = "";

		foreach (regs[i]) begin
			regs[i] = 32'h0;
			reg_init[i] = (i == 0);
		end
	endfunction

	function bit [31:0] read_reg(bit [4:0] r);
		if (!reg_init[r] && note == "")
			note = $sformatf("program reads uninitialized x%0d at pc 0x%08h", r, pc);
		return regs[r];
	endfunction

	//executing one instruction
	//  0 -> it retires; 'exp' holds what the DUT should report
	//  returns cause  : it ends the run with this fault cause at 'pc'; model state is unchanged

	function bit [3:0] step(retire_item exp);
		bit [31:0] w, nxt, a, b, value, addr, raw, imm_i, imm_s, imm_b, imm_j;
		bit [6:0] op, f7;
		bit [4:0] rd, rs1, rs2;
		bit [2:0] f3;
		bit has_value;
		bit take;
		bit is_load;
		int width, lane;

		if (pc >= 32'h0000_4000) return 4'h1;
		w = imem.exists(pc >> 2) ? imem[pc >> 2] : 32'h0;
		op = w[6:0];   
		rd  = w[11:7];   
		f3 = w[14:12];
		rs1 = w[19:15]; 
		rs2 = w[24:20];  
		f7 = w[31:25];
		imm_i = {{20{w[31]}}, w[31:20]};
		imm_s = {{20{w[31]}}, w[31:25], w[11:7]};
		imm_b = {{19{w[31]}}, w[31], w[7], w[30:25], w[11:8], 1'b0};
		imm_j = {{11{w[31]}}, w[31], w[19:12], w[20], w[30:21], 1'b0};
		nxt = pc + 4;
		has_value = 0;
		exp.pc = pc;
		exp.instr = w;
		exp.rd_we = 0;
		exp.rd = 0;
		exp.rd_data = 0;
		exp.mem_valid = 0;
		exp.mem_write = 0;
		exp.mem_addr = 0;
		exp.mem_wmask = 0;
		exp.mem_wdata = 0;
		exp.mem_rdata = 0;

		case (op)

			7'h37: begin
				value = {w[31:12], 12'h0}; has_value = 1;
			end


			7'h17: begin 
				value = pc + {w[31:12], 12'h0}; has_value = 1; 
			end


			7'h6F: begin // JAL
				nxt = pc + imm_j;
				value = pc + 4;
				has_value = 1;
				if (nxt[1:0] != 2'b00) return 4'h9;
			end


			7'h67: begin // JALR
				if (f3 != 3'd0) return 4'h2;
				nxt = (read_reg(rs1) + imm_i) & ~32'h1;
				value = pc + 4;
				has_value = 1;
				if (nxt[1:0] != 2'b00) return 4'h9;
			end


			7'h63: begin // branches
				if (f3 == 3'd2 || f3 == 3'd3) return 4'h2;
				a = read_reg(rs1);
				b = read_reg(rs2);
				case (f3)
					3'd0:    take = (a == b);
					3'd1:    take = (a != b);
					3'd4:    take = ($signed(a) <  $signed(b));
					3'd5:    take = ($signed(a) >= $signed(b));
					3'd6:    take = (a <  b);
				  	default: take = (a >= b);
				endcase
				if (take) begin
				  nxt = pc + imm_b;
				  if (nxt[1:0] != 2'b00) return 4'h9;
				end
			end


			7'h13, 7'h33: begin // ALU immediate / register
				if (op == 7'h13) begin //illegal funct7 encodings
					if (!((f3 inside {3'd0, 3'd2, 3'd3, 3'd4, 3'd6, 3'd7}) || 
								(f3 == 3'd1 && f7 == 7'h00) || 
								(f3 == 3'd5 && (f7 == 7'h00 || 
								f7 == 7'h20)))) return 4'h2;

				a = read_reg(rs1);
				b = imm_i;
				end
				else begin
					if (!(f7 == 7'h00 || (f7 == 7'h20 && (f3 == 3'd0 || f3 == 3'd5)))) return 4'h2;
				  	a = read_reg(rs1);  
					b = read_reg(rs2);
				end

				case (f3)
					3'd0: value = (op == 7'h33 && f7 == 7'h20) ? a - b : a + b;
				  	3'd1: value = a << b[4:0];
				  	3'd2: value = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
				  	3'd3: value = (a < b) ? 32'd1 : 32'd0;
				  	3'd4: value = a ^ b;
				  	3'd5: value = (f7 == 7'h20) ? 32'($signed(a) >>> b[4:0]) : a >> b[4:0];
				  	3'd6: value = a | b;
					default: value = a & b;
				endcase
				has_value = 1;
			end


			7'h03, 7'h23: begin // loads / stores
				is_load = (op == 7'h03);
				if (is_load  && !(f3 inside {3'd0, 3'd1, 3'd2, 3'd4, 3'd5})) return 4'h2;
				if (!is_load && !(f3 inside {3'd0, 3'd1, 3'd2})) return 4'h2;

				addr  = read_reg(rs1) + (is_load ? imm_i : imm_s);
				width = 1 << f3[1:0];

				if ((addr % width) != 0) return is_load ? 4'h5 : 4'h7;  // misaligned
				if (addr < 32'h0001_0000 || addr > 32'h0001_3FFF) return is_load ? 4'h6 : 4'h8;  // access

				lane = addr[1:0];
				raw  = dmem.exists(addr[13:2]) ? dmem[addr[13:2]] : 32'h0;
				exp.mem_valid = 1;
				exp.mem_write = !is_load;
				exp.mem_addr = addr;
				exp.mem_rdata = raw;

				if (is_load) begin
					value = raw >> (8 * lane);
					case(f3)
						3'd0: value = {{24{value[7]}},  value[7:0]}; // LB
						3'd1: value = {{16{value[15]}}, value[15:0]}; // LH
						3'd4: value = {24'h0, value[7:0]}; // LBU
						3'd5: value = {16'h0, value[15:0]}; // LHU
						default: ; // LW
					endcase
					has_value = 1;
				end
				else begin
					b = read_reg(rs2);

					if (width == 1) b = b & 32'h0000_00FF;
					if (width == 2) b = b & 32'h0000_FFFF;

					exp.mem_wmask = ((width == 1) ? 4'b0001 : (width == 2) ? 4'b0011 : 4'b1111) << lane;
					exp.mem_wdata = b << (8 * lane);

					for (int i = 0; i < 4; i++) begin
						if (exp.mem_wmask[i]) raw[8*i +: 8] = exp.mem_wdata[8*i +: 8];
					end
					
					dmem [addr[13:2]] = raw;
				end
			end


			7'h0F: if (f3 != 3'd0) return 4'h2; // FENCE: no-op


			7'h73: begin // SYSTEM
				if (w == 32'h0000_0073) return 4'h4; // ECALL
				if (w == 32'h0010_0073) return 4'h3; // EBREAK	
				return 4'h2;
			end


			default: return 4'h2; // ILLEGAL


		endcase


		if (has_value && rd != 5'd0) begin 
			regs[rd] = value;
			reg_init[rd] = 1;
			exp.rd_we = 1;
			exp.rd = rd;
			exp.rd_data = value;
		end


		pc = nxt;

		return 4'h0;
	endfunction

endclass
