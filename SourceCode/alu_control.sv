module alu_control(
	input logic [1:0] alu_op,   // from control_unit
	input logic [2:0] func3,
	input logic [6:0] func7,
	output logic [1:0] log_fn,
	output logic add_sub,
	output logic [1:0] shift_fn,
	output logic mux1_sel,
	output logic [1:0] mux2_sel
);

	// alu_op encoding (must match control_unit)
	localparam ALUOP_ADD    = 2'b00; // loads, stores, LUI, AUIPC, JAL, JALR
	localparam ALUOP_SUB    = 2'b01; // branches (compare via zero / altb / altbu)
	localparam ALUOP_R_TYPE = 2'b10; // R-type: decode func3 / func7
	localparam ALUOP_I_TYPE = 2'b11; // I-type ALU: decode func3 (func7 only for SRAI)

	localparam mux1_adder = 1'b0;
	localparam mux1_shift = 1'b1;
	localparam mux2_altb = 2'b00;
	localparam mux2_altbu = 2'b01;
	localparam mux2_add_shift = 2'b10;
	localparam mux2_logic = 2'b11;

	// must match logic_unit / shift_unit encodings
	localparam LOG_XOR = 2'b00;
	localparam LOG_OR  = 2'b01;
	localparam LOG_AND = 2'b10;
	localparam SHIFT_SLL = 2'b00;
	localparam SHIFT_SRL = 2'b01;
	localparam SHIFT_SRA = 2'b10;

	always_comb begin
		// defaults: plain add
		log_fn = LOG_XOR;
		add_sub = 1'b0;
		shift_fn = SHIFT_SLL;
		mux1_sel = mux1_adder;
		mux2_sel = mux2_add_shift;

		case (alu_op)
			ALUOP_ADD: begin
				add_sub = 1'b0;
			end

			ALUOP_SUB: begin
				add_sub = 1'b1;
			end

			ALUOP_R_TYPE, ALUOP_I_TYPE: begin
				case (func3)
					3'b000: begin //add, sub (sub only for R-type; for addi func7 is immediate bits)
						mux1_sel = mux1_adder;
						add_sub = (alu_op == ALUOP_R_TYPE) ? func7[5] : 1'b0;
						mux2_sel = mux2_add_shift;
					end

					3'b001: begin //sll
						mux1_sel = mux1_shift;
						shift_fn = SHIFT_SLL;
						mux2_sel = mux2_add_shift;
					end

					3'b010: begin //slt
						mux2_sel = mux2_altb;
						add_sub = 1'b1;
					end

					3'b011: begin //sltu
						mux2_sel = mux2_altbu;
						add_sub = 1'b1;
					end

					3'b100: begin //xor
						mux2_sel = mux2_logic;
						log_fn = LOG_XOR;
					end

					3'b101: begin //srl and sra (func7[5] is valid for both R-type and SRAI)
						mux1_sel = mux1_shift;
						mux2_sel = mux2_add_shift;
						shift_fn = func7[5] ? SHIFT_SRA : SHIFT_SRL;
					end

					3'b110: begin //or
						mux2_sel = mux2_logic;
						log_fn = LOG_OR;
					end

					3'b111: begin //and
						mux2_sel = mux2_logic;
						log_fn = LOG_AND;
					end

					default: ;
				endcase
			end

			default: ;
		endcase
	end
endmodule
