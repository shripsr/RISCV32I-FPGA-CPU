`timescale 1ns/1ps

// Run from the tb/ folder so $readmemh finds program.hex:
//   cd tb ; vlog -sv ../SourceCode/instr_mem.sv tb_instr_mem.sv ; vsim -c tb_instr_mem -do "run -all; quit -f"
module tb_instr_mem;

    logic [31:0] addr;
    logic [31:0] instr;
    int errors = 0;

    instr_mem uut (.*);

    task automatic check(input string name, input [31:0] a, input [31:0] exp);
        addr = a; #1;
        if (instr !== exp) begin
            $display("[FAIL] %-28s addr=%h exp %h got %h", name, a, exp, instr); errors++;
        end
    endtask

    initial begin
        $display("\n===== TESTING INSTR MEM =====");

        // Words from program.hex, one per 4-byte address
        check("word 0",              32'h0,  32'h00000013);
        check("word 1",              32'h4,  32'hdeadbeef);
        check("word 2",              32'h8,  32'h12345678);
        check("word 3",              32'hC,  32'hcafef00d);

        // Unaligned addresses fall inside the same word
        check("addr 5 -> word 1",    32'h5,  32'hdeadbeef);
        check("addr 7 -> word 1",    32'h7,  32'hdeadbeef);

        // Locations the file doesn't cover must be zero, not x
        check("unfilled word 4",     32'h10, 32'h0);
        check("last word (255)",     32'h3FC, 32'h0);

        // Out-of-range address wraps (only addr[9:2] is used)
        check("wrap 0x400 -> word 0", 32'h400, 32'h00000013);

        // Combinational: changing addr changes instr with no clock
        addr = 32'h4; #1;
        if (instr !== 32'hdeadbeef) begin $display("[FAIL] comb read"); errors++; end
        addr = 32'h8; #1;
        if (instr !== 32'h12345678) begin $display("[FAIL] comb read 2"); errors++; end

        // Every unfilled word is zero
        for (int i = 4; i < 256; i++) check($sformatf("zero fill %0d", i), i*4, 32'h0);

        if (errors == 0) $display("[PASS] instr_mem: all tests passed");
        else             $display("[FAIL] instr_mem: %0d errors", errors);
        $finish;
    end
endmodule
