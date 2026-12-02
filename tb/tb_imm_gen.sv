`timescale 1ns/1ps

module tb_imm_gen;

    logic [31:0] instr, imm;
    int errors = 0;

    imm_gen uut (.instr(instr), .imm(imm));

    task automatic check(input string name, input [31:0] expected);
        #1;
        if (imm !== expected) begin
            $display("[FAIL] %-8s instr=%h exp=%h got=%h", name, instr, expected, imm); errors++;
        end
    endtask

    // Encoders built straight from the RISC-V spec bit layouts
    function automatic [31:0] enc_i(input [6:0] op, input [11:0] v);
        return {v, 5'd3, 3'd0, 5'd4, op};
    endfunction
    function automatic [31:0] enc_s(input [11:0] v);
        return {v[11:5], 5'd3, 5'd4, 3'd2, v[4:0], 7'b0100011};
    endfunction
    function automatic [31:0] enc_b(input [12:0] v);
        return {v[12], v[10:5], 5'd3, 5'd4, 3'd0, v[4:1], v[11], 7'b1100011};
    endfunction
    function automatic [31:0] enc_u(input [6:0] op, input [19:0] v);
        return {v, 5'd4, op};
    endfunction
    function automatic [31:0] enc_j(input [20:0] v);
        return {v[20], v[10:1], v[11], v[19:12], 5'd1, 7'b1101111};
    endfunction

    // I-type-immediate opcodes: ALU-imm, load, JALR, SYSTEM
    logic [6:0] op_i [4] = '{7'b0010011, 7'b0000011, 7'b1100111, 7'b1110011};

    logic [11:0] i12;
    logic [12:0] b13;
    logic [20:0] j21;
    logic [19:0] u20;

    initial begin
        $display("\n===== TESTING IMM GEN =====");

        // Directed extremes
        instr = enc_i(7'b0010011, 12'h7FF);  check("I max", 32'h000007FF);
        instr = enc_i(7'b0010011, 12'hFFF);  check("I -1",  32'hFFFFFFFF);
        instr = enc_i(7'b0010011, 12'h800);  check("I min", 32'hFFFFF800);
        instr = enc_b(13'h0FFE);             check("B max", 32'h00000FFE);
        instr = enc_b(13'h1000);             check("B min", 32'hFFFFF000);
        instr = enc_j(21'h0FFFFE);           check("J max", 32'h000FFFFE);
        instr = enc_j(21'h100000);           check("J min", 32'hFFF00000);
        instr = enc_u(7'b0110111, 20'hFFFFF); check("LUI",  32'hFFFFF000);
        instr = 32'hFFFFFF00 | 7'b0110011;   check("R-type -> 0", 32'h0);
        instr = 32'hFFFFFF80;                check("op=0 -> 0",   32'h0);

        // Random sweeps per format
        for (int n = 0; n < 5000; n++) begin
            i12 = $urandom; b13 = $urandom; b13[0] = 0; j21 = $urandom; j21[0] = 0; u20 = $urandom;

            for (int k = 0; k < 4; k++) begin
                instr = enc_i(op_i[k], i12); check("I", {{20{i12[11]}}, i12});
            end
            instr = enc_s(i12);              check("S", {{20{i12[11]}}, i12});
            instr = enc_b(b13);              check("B", {{19{b13[12]}}, b13});
            instr = enc_u(7'b0110111, u20);  check("LUI",   {u20, 12'b0});
            instr = enc_u(7'b0010111, u20);  check("AUIPC", {u20, 12'b0});
            instr = enc_j(j21);              check("J", {{11{j21[20]}}, j21});
        end

        if (errors == 0) $display("[PASS] imm_gen: all tests passed");
        else             $display("[FAIL] imm_gen: %0d errors", errors);
        $finish;
    end
endmodule
