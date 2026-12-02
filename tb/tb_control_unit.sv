`timescale 1ns/1ps

module tb_control_unit;

    logic [6:0]  opcode;
    logic [11:0] imm_12;
    logic        reg_write, alu_src, mem_read, mem_write, branch, jump, jalr, ecall, ebreak;
    logic [1:0]  alu_a_sel, alu_op, wb_sel;
    int errors = 0;

    control_unit uut (.*);

    // Packed as {reg_write, alu_src, alu_a_sel[1:0], alu_op[1:0], wb_sel[1:0],
    //            mem_read, mem_write, branch, jump, jalr, ecall, ebreak}
    localparam W = 15;

    task automatic check(input string name, input [6:0] op, input [11:0] imm, input [W-1:0] exp);
        logic [W-1:0] got;
        opcode = op; imm_12 = imm; #1;
        got = {reg_write, alu_src, alu_a_sel, alu_op, wb_sel, mem_read, mem_write, branch, jump, jalr, ecall, ebreak};
        if (got !== exp) begin
            $display("[FAIL] %-10s got %b exp %b", name, got, exp);
            $display("       (rw,src,a_sel,aluop,wb,mr,mw,br,j,jalr,ec,eb)");
            errors++;
        end
    endtask

    // A_RS1=00 A_PC=01 A_ZERO=10 | WB_ALU=00 WB_MEM=01 WB_PC4=10
    initial begin
        $display("\n===== TESTING CONTROL UNIT =====");
        //                                       rw  src a_sel  aluop  wb    mr  mw  br  j   jalr ec  eb
        check("R-type", 7'b0110011, 12'h000, {1'b1,1'b0,2'b00,2'b10,2'b00,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0});
        check("I-ALU",  7'b0010011, 12'h000, {1'b1,1'b1,2'b00,2'b11,2'b00,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0});
        check("LOAD",   7'b0000011, 12'h000, {1'b1,1'b1,2'b00,2'b00,2'b01,1'b1,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0});
        check("STORE",  7'b0100011, 12'h000, {1'b0,1'b1,2'b00,2'b00,2'b00,1'b0,1'b1,1'b0,1'b0,1'b0,1'b0,1'b0});
        check("BRANCH", 7'b1100011, 12'h000, {1'b0,1'b0,2'b00,2'b01,2'b00,1'b0,1'b0,1'b1,1'b0,1'b0,1'b0,1'b0});
        check("JAL",    7'b1101111, 12'h000, {1'b1,1'b0,2'b00,2'b00,2'b10,1'b0,1'b0,1'b0,1'b1,1'b0,1'b0,1'b0});
        check("JALR",   7'b1100111, 12'h000, {1'b1,1'b1,2'b00,2'b00,2'b10,1'b0,1'b0,1'b0,1'b1,1'b1,1'b0,1'b0});
        check("LUI",    7'b0110111, 12'h000, {1'b1,1'b1,2'b10,2'b00,2'b00,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0});
        check("AUIPC",  7'b0010111, 12'h000, {1'b1,1'b1,2'b01,2'b00,2'b00,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0});
        check("ECALL",  7'b1110011, 12'h000, {1'b0,1'b0,2'b00,2'b00,2'b00,1'b0,1'b0,1'b0,1'b0,1'b0,1'b1,1'b0});
        check("EBREAK", 7'b1110011, 12'h001, {1'b0,1'b0,2'b00,2'b00,2'b00,1'b0,1'b0,1'b0,1'b0,1'b0,1'b0,1'b1});
        check("SYS-other", 7'b1110011, 12'h302, '0);

        // Every unused opcode must be fully inert
        for (int op = 0; op < 128; op++) begin
            if (!(op[6:0] inside {7'b0110011, 7'b0010011, 7'b0000011, 7'b0100011, 7'b1100011,
                                  7'b1101111, 7'b1100111, 7'b0110111, 7'b0010111, 7'b1110011}))
                check($sformatf("op=%b", op[6:0]), op[6:0], 12'h000, '0);
        end

        if (errors == 0) $display("[PASS] control_unit: all tests passed");
        else             $display("[FAIL] control_unit: %0d errors", errors);
        $finish;
    end
endmodule
