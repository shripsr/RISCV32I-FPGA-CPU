module branch_control(
    input logic [2:0] func3,     // instr[14:12], picks which branch
    input logic zero,            // from ALU: rs1 == rs2
    input logic altb,            // from ALU: rs1 <  rs2 (signed)
    input logic altbu,           // from ALU: rs1 <  rs2 (unsigned)
    output logic take_branch     // 1 = condition true
);

    always_comb begin
        case (func3)
            3'b000: take_branch = zero;   // BEQ
            3'b001: take_branch = ~zero;   // BNE
            3'b100: take_branch = altb;   // BLT
            3'b101: take_branch = ~altb;   // BGE
            3'b110: take_branch = altbu;   // BLTU
            3'b111: take_branch = ~altbu;   // BGEU
            default: take_branch = 1'b0; // 010, 011 aren't valid branches
        endcase
    end

endmodule
