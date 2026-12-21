// all rv32i_core_top pins in one bundle.

interface cpu_if(input logic clk);
	logic rst;
	//instruction memory
	logic [31:0] imem_addr;
	logic imem_en;
	logic [31:0] imem_rdata;
	//data memory
	logic [31:0] dmem_addr;
	logic dmem_re;
	logic dmem_we;
	logic [3:0]  dmem_wmask;
	logic [31:0] dmem_wdata;
	logic [31:0] dmem_rdata;
	//terminal diagnostics
	logic halted;
	logic [31:0] fault_pc;
	logic [3:0] fault_cause;
	//retirement trace
	logic retire_valid;
	logic [31:0] retire_pc;
	logic [31:0] retire_instr;
	logic [4:0] retire_rd;
	logic retire_rd_we;
	logic [31:0] retire_rd_data;
	logic retire_mem_valid;
	logic retire_mem_write;
	logic [31:0] retire_mem_addr;
	logic [3:0]  retire_mem_wmask;
	logic [31:0] retire_mem_wdata;
	logic [31:0] retire_mem_rdata;

	clocking imem_cb @(posedge clk);
		input imem_en;
		input imem_addr;
		output imem_rdata;
	endclocking
	
	//DMEM gaent
	clocking  dmem_cb @(posedge clk);
		input dmem_re;
		input dmem_we;
		input dmem_addr;
		input dmem_wmask;
		input dmem_wdata;

		output dmem_rdata;
	endclocking

	//monitor's view
	clocking mon_cb @(posedge clk);
		input retire_valid;
		input retire_pc;
		input retire_instr;
		input retire_rd;
		input retire_rd_we;
		input retire_rd_data;
		input retire_mem_valid;
		input retire_mem_write;
		input retire_mem_addr;
		input retire_mem_wmask;
		input retire_mem_wdata;
		input retire_mem_rdata;
	endclocking

endinterface



