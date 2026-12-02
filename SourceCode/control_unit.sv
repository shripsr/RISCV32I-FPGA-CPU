module control_unit(
	input logic [6:0] opcode,
	input logic [11:0] imm_12,   // instr[31:20], used to tell ECALL from EBREAK

	output logic reg_write,
	output logic alu_src,        // 0 = rs2, 1 = imm (ALU operand B)
	output logic [1:0] alu_a_sel,// ALU operand A: 00 = rs1, 01 = PC, 10 = zero
	output logic [1:0] alu_op,   // to alu_control
	output logic [1:0] wb_sel,   // write-back: 00 = ALU, 01 = load data, 10 = PC+4
	output logic mem_read,
	output logic mem_write,
	output logic branch,
	output logic jump,
	output logic jalr,           // with jump: 1 = target is ALU result & ~1, 0 = PC + imm (JAL)
	output logic ecall,
	output logic ebreak
);

	// alu_op encoding (must match alu_control)
	localparam ALUOP_ADD    = 2'b00;
	localparam ALUOP_SUB    = 2'b01;
	localparam ALUOP_R_TYPE = 2'b10;
	localparam ALUOP_I_TYPE = 2'b11;

	// alu_a_sel encoding
	localparam A_RS1  = 2'b00;
	localparam A_PC   = 2'b01;
	localparam A_ZERO = 2'b10;

	// wb_sel encoding
	localparam WB_ALU = 2'b00;
	localparam WB_MEM = 2'b01;
	localparam WB_PC4 = 2'b10;

	always_comb begin
		reg_write = 1'b0;
		alu_src = 1'b0;
		alu_a_sel = A_RS1;
		alu_op = ALUOP_ADD;
		wb_sel = WB_ALU;
		mem_read = 1'b0;
		mem_write = 1'b0;
		branch = 1'b0;
		jump = 1'b0;
		jalr = 1'b0;
		ecall = 1'b0;
		ebreak = 1'b0;

		case (opcode)
			7'b0110011: begin //r type
				reg_write = 1'b1;
				alu_src = 1'b0;
				alu_op = ALUOP_R_TYPE;
			end

			7'b0010011: begin //i type
				reg_write = 1'b1;
				alu_src = 1'b1;
				alu_op = ALUOP_I_TYPE;
			end

			7'b0000011: begin //i type load
				reg_write = 1'b1;
				alu_src = 1'b1;
				alu_op = ALUOP_ADD;
				wb_sel = WB_MEM;
				mem_read = 1'b1;
			end

			7'b0100011: begin //s type
				alu_src = 1'b1;
				alu_op = ALUOP_ADD;
				mem_write = 1'b1;
			end

			7'b1100011: begin //branch
				branch = 1'b1;
				alu_src = 1'b0;
				alu_op = ALUOP_SUB;
			end

			7'b1101111: begin //jal: target = PC + imm (separate adder), rd = PC+4
				jump = 1'b1;
				reg_write = 1'b1;
				alu_op = ALUOP_ADD;
				wb_sel = WB_PC4;
			end

			7'b1100111: begin //jalr: target = (rs1 + imm) & ~1 from ALU, rd = PC+4
				reg_write = 1'b1;
				alu_src = 1'b1;
				alu_op = ALUOP_ADD;
				wb_sel = WB_PC4;
				jump = 1'b1;
				jalr = 1'b1;
			end

			7'b0110111: begin // LUI: rd = 0 + imm
				reg_write = 1'b1;
				alu_src = 1'b1;
				alu_a_sel = A_ZERO;
				alu_op = ALUOP_ADD;
			end

			7'b0010111: begin // AUIPC: rd = PC + imm
				reg_write = 1'b1;
				alu_src = 1'b1;
				alu_a_sel = A_PC;
				alu_op = ALUOP_ADD;
			end

			7'b1110011: begin //ecall ebreak
				if (imm_12 == 12'h000) begin
					ecall = 1'b1;
				end else if (imm_12 == 12'h001) begin
					ebreak = 1'b1;
				end
			end

			default: ;

		endcase
	end
endmodule
