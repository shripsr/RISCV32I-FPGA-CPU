`timescale 1ns/1ps

module tb_alu_control;

    logic [1:0] alu_op;
    logic [2:0] func3;
    logic [6:0] func7;
    logic [1:0] log_fn, shift_fn, mux2_sel;
    logic       add_sub, mux1_sel;
    int errors = 0;

    alu_control uut (.*);

    // log_fn is only compared when the logic path is selected, shift_fn only
    // when the shift path is selected (otherwise they are don't-cares).
    task automatic check(input string name, input logic e_sub, input logic [1:0] e_log,
                         input logic [1:0] e_shift, input logic e_m1, input logic [1:0] e_m2);
        #1;
        if ({add_sub, mux1_sel, mux2_sel} !== {e_sub, e_m1, e_m2} ||
            (e_m2 == 2'b11 && log_fn !== e_log) ||
            (e_m1 && e_m2 == 2'b10 && shift_fn !== e_shift)) begin
            $display("[FAIL] %-12s got sub=%b m1=%b m2=%b log=%b sh=%b | exp sub=%b m1=%b m2=%b log=%b sh=%b",
                     name, add_sub, mux1_sel, mux2_sel, log_fn, shift_fn, e_sub, e_m1, e_m2, e_log, e_shift);
            errors++;
        end
    endtask

    // alu_op: 00 add, 01 sub, 10 R-type, 11 I-type
    task automatic rt(input [2:0] f3, input [6:0] f7, input string n, input logic e_sub,
                      input [1:0] e_log, input [1:0] e_shift, input e_m1, input [1:0] e_m2);
        alu_op = 2'b10; func3 = f3; func7 = f7; check({"R-", n}, e_sub, e_log, e_shift, e_m1, e_m2);
    endtask
    task automatic it(input [2:0] f3, input [6:0] f7, input string n, input logic e_sub,
                      input [1:0] e_log, input [1:0] e_shift, input e_m1, input [1:0] e_m2);
        alu_op = 2'b11; func3 = f3; func7 = f7; check({"I-", n}, e_sub, e_log, e_shift, e_m1, e_m2);
    endtask

    initial begin
        $display("\n===== TESTING ALU CONTROL =====");

        // Load/store/etc: add; branch: sub (func3/func7 must be ignored)
        for (int f = 0; f < 8; f++) begin
            alu_op = 2'b00; func3 = f[2:0]; func7 = 7'h20; check("ADD op", 0, 0, 0, 0, 2'b10);
            alu_op = 2'b01; func3 = f[2:0]; func7 = 7'h00; check("SUB op", 1, 0, 0, 0, 2'b10);
        end

        // R-type
        rt(3'b000, 7'h00, "ADD",  0, 0, 0, 0, 2'b10);
        rt(3'b000, 7'h20, "SUB",  1, 0, 0, 0, 2'b10);
        rt(3'b001, 7'h00, "SLL",  0, 0, 2'b00, 1, 2'b10);
        rt(3'b010, 7'h00, "SLT",  1, 0, 0, 0, 2'b00);
        rt(3'b011, 7'h00, "SLTU", 1, 0, 0, 0, 2'b01);
        rt(3'b100, 7'h00, "XOR",  0, 2'b00, 0, 0, 2'b11);
        rt(3'b101, 7'h00, "SRL",  0, 0, 2'b01, 1, 2'b10);
        rt(3'b101, 7'h20, "SRA",  0, 0, 2'b10, 1, 2'b10);
        rt(3'b110, 7'h00, "OR",   0, 2'b01, 0, 0, 2'b11);
        rt(3'b111, 7'h00, "AND",  0, 2'b10, 0, 0, 2'b11);

        // I-type: ADDI must never subtract even if imm bits look like func7[5]
        it(3'b000, 7'h20, "ADDI",  0, 0, 0, 0, 2'b10);
        it(3'b001, 7'h00, "SLLI",  0, 0, 2'b00, 1, 2'b10);
        it(3'b010, 7'h20, "SLTI",  1, 0, 0, 0, 2'b00);
        it(3'b011, 7'h00, "SLTIU", 1, 0, 0, 0, 2'b01);
        it(3'b100, 7'h20, "XORI",  0, 2'b00, 0, 0, 2'b11);
        it(3'b101, 7'h00, "SRLI",  0, 0, 2'b01, 1, 2'b10);
        it(3'b101, 7'h20, "SRAI",  0, 0, 2'b10, 1, 2'b10);
        it(3'b110, 7'h00, "ORI",   0, 2'b01, 0, 0, 2'b11);
        it(3'b111, 7'h00, "ANDI",  0, 2'b10, 0, 0, 2'b11);

        if (errors == 0) $display("[PASS] alu_control: all tests passed");
        else             $display("[FAIL] alu_control: %0d errors", errors);
        $finish;
    end
endmodule
