module imm_gen (
    input logic [31:0] instr,
    output logic [31:0] imm
);

always_comb begin
    case (instr[6:0])
        // I-type: 20 sign + 12 = 32
        7'b0010011, 7'b0000011, 7'b1100111,   // ALU-imm, loads, JALR
        7'b1110011:                           // ECALL/EBREAK (imm field unused by datapath)
            imm = { {20{instr[31]}}, instr[31:20] };

        // S-type: 20 sign + 7 + 5 = 32
        7'b0100011:                           // stores
            imm = { {20{instr[31]}}, instr[31:25], instr[11:7] };

        // B-type: 19 sign + 1 + 1 + 6 + 4 + 1 = 32
        7'b1100011:                           // branches
            imm = { {19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0 };

        // U-type: 20 + 12 zeros = 32 (no sign extension)
        7'b0110111, 7'b0010111:               // LUI, AUIPC
            imm = { instr[31:12], 12'b0 };

        // J-type: 11 sign + 1 + 8 + 1 + 10 + 1 = 32
        7'b1101111:                           // JAL
            imm = { {11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0 };

        default: imm = 32'b0;
    endcase
end

endmodule
