module tb_top;

	import uvm_pkg::*;
	import cpu_pkg::*;

	logic clk =1'b0;
	always #5 clk = ~clk;

	cpu_if vif(clk);

	rv32i_core_top #(.TRACE_EN(1'b1)) dut(
		.clk(clk),
		.rst(vif.rst),
		.imem_addr(vif.imem_addr),
		.imem_en(vif.imem_en),
		.imem_rdata(vif.imem_rdata),

		.dmem_addr(vif.dmem_addr),
		.dmem_re(vif.dmem_re),
		.dmem_we(vif.dmem_we),
		.dmem_wmask(vif.dmem_wmask),
		.dmem_wdata(vif.dmem_wdata),
		.dmem_rdata(vif.dmem_rdata),

		.halted(vif.halted),
		.fault_pc(vif.fault_pc),
		.fault_cause(vif.fault_cause),

		.retire_valid(vif.retire_valid),
		.retire_pc(vif.retire_pc),
		.retire_instr(vif.retire_instr),
		.retire_rd(vif.retire_rd),
		.retire_rd_we(vif.retire_rd_we),
		.retire_rd_data(vif.retire_rd_data),
		.retire_mem_valid(vif.retire_mem_valid),
		.retire_mem_write(vif.retire_mem_write),
		.retire_mem_addr(vif.retire_mem_addr),
		.retire_mem_wmask(vif.retire_mem_wmask),
		.retire_mem_wdata(vif.retire_mem_wdata),
		.retire_mem_rdata(vif.retire_mem_rdata)
	);

	assign vif.imem_rdata = 32'h0000_0013;
	assign vif.dmem_rdata = 32'h0;

	initial begin
		uvm_config_db#(virtual cpu_if)::set(null, "uvm_test_top*", "vif", vif); //test all below it 
		run_test();
	end
endmodule



