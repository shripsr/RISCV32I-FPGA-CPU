`timescale 1ns/1ps

module tb_next_pc;

    logic [31:0] pc, imm, alu_out;
    logic        branch, take_branch, jump, jalr;
    logic [31:0] next_pc, pc_4;
    int errors = 0;

    next_pc uut (.*);

    // Reference model, written independently of the DUT's if/else structure
    function automatic logic [31:0] expected_next();
        if (jump && jalr)                     return {alu_out[31:1], 1'b0};
        else if (jump)                        return pc + imm;
        else if (branch && take_branch)       return pc + imm;
        else                                  return pc + 32'd4;
    endfunction

    task automatic check(input string name);
        #1;
        if (next_pc !== expected_next()) begin
            $display("[FAIL] %-28s exp %h got %h", name, expected_next(), next_pc);
            errors++;
        end
        if (pc_4 !== pc + 32'd4) begin
            $display("[FAIL] %-28s pc_4 exp %h got %h", name, pc + 32'd4, pc_4);
            errors++;
        end
    endtask

    initial begin
        $display("\n===== TESTING NEXT PC =====");

        // Directed cases
        pc = 32'h0000_0100; imm = 32'h0000_0040; alu_out = 32'h0000_2001;

        {branch, take_branch, jump, jalr} = 4'b0000; check("sequential (PC+4)");
        {branch, take_branch, jump, jalr} = 4'b1000; check("branch not taken");
        {branch, take_branch, jump, jalr} = 4'b1100; check("branch taken");
        {branch, take_branch, jump, jalr} = 4'b0100; check("take_branch alone (not a branch)");
        {branch, take_branch, jump, jalr} = 4'b0010; check("JAL");
        {branch, take_branch, jump, jalr} = 4'b0011; check("JALR");

        // JALR must clear bit 0 of the target
        alu_out = 32'h0000_2001;
        {branch, take_branch, jump, jalr} = 4'b0011; #1;
        if (next_pc !== 32'h0000_2000) begin
            $display("[FAIL] JALR bit 0 not cleared: got %h", next_pc); errors++;
        end

        // Negative immediates (backward branch / jump)
        imm = -32'sd16;
        {branch, take_branch, jump, jalr} = 4'b1100; check("backward branch taken");
        {branch, take_branch, jump, jalr} = 4'b0010; check("backward JAL");
        imm = -32'sd4;
        {branch, take_branch, jump, jalr} = 4'b1100; #1;
        if (next_pc !== 32'h0000_00FC) begin
            $display("[FAIL] backward branch target: got %h", next_pc); errors++;
        end

        // Wraparound at the top of the address space
        pc = 32'hFFFF_FFFC; imm = 32'd8;
        {branch, take_branch, jump, jalr} = 4'b0000; check("PC+4 wraps to 0");
        {branch, take_branch, jump, jalr} = 4'b0010; check("JAL wraps");

        // Exhaustive over all 16 control combinations, several random values
        for (int n = 0; n < 50; n++) begin
            pc = $urandom; imm = $urandom; alu_out = $urandom;
            for (int c = 0; c < 16; c++) begin
                {branch, take_branch, jump, jalr} = c[3:0];
                check($sformatf("random n=%0d ctrl=%b", n, c[3:0]));
            end
        end

        if (errors == 0) $display("[PASS] next_pc: all tests passed");
        else             $display("[FAIL] next_pc: %0d errors", errors);
        $finish;
    end
endmodule
