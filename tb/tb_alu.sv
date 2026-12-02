`timescale 1ns/1ps

module tb_alu;

    logic [31:0] a, b, alu_out;
    logic [1:0]  log_fn, shift_fn, mux2_sel;
    logic        add_sub, mux1_sel;
    logic        zero, altb, altbu;
    int errors = 0;

    alu uut (.*);

    // Reference model for the full datapath selected by the control bits
    function automatic [31:0] model();
        logic [31:0] arith, shift, logic_r, m1;
        arith = add_sub ? (a - b) : (a + b);
        case (shift_fn)
            2'b00:   shift = a << b[4:0];
            2'b01:   shift = a >> b[4:0];
            2'b10:   shift = $signed(a) >>> b[4:0];
            default: shift = 32'b0;
        endcase
        case (log_fn)
            2'b00:   logic_r = a ^ b;
            2'b01:   logic_r = a | b;
            2'b10:   logic_r = a & b;
            default: logic_r = 32'b0;
        endcase
        m1 = mux1_sel ? shift : arith;
        case (mux2_sel)
            2'b00:   return {31'b0, $signed(a) < $signed(b)};
            2'b01:   return {31'b0, a < b};
            2'b10:   return m1;
            default: return logic_r;
        endcase
    endfunction

    task automatic run(input [31:0] ta, input [31:0] tb_);
        a = ta; b = tb_; #1;
        // SLT/SLTU read the compare flags, which are only valid when subtracting
        // (alu_control always sets add_sub for them), so skip the invalid combo.
        if (mux2_sel[1] == 1'b0 && !add_sub) return;
        if (alu_out !== model()) begin
            $display("[FAIL] a=%h b=%h sub=%b m1=%b m2=%b log=%b sh=%b exp %h got %h",
                     a, b, add_sub, mux1_sel, mux2_sel, log_fn, shift_fn, model(), alu_out);
            errors++;
        end
        // Flags are only meaningful as a subtract
        if (add_sub) begin
            if (zero  !== (a == b))                  begin $display("[FAIL] zero  a=%h b=%h", a, b); errors++; end
            if (altb  !== ($signed(a) < $signed(b))) begin $display("[FAIL] altb  a=%h b=%h", a, b); errors++; end
            if (altbu !== (a < b))                   begin $display("[FAIL] altbu a=%h b=%h", a, b); errors++; end
        end
    endtask

    initial begin
        $display("\n===== TESTING ALU =====");

        // Every control combination x directed + random operands
        for (int c = 0; c < 128; c++) begin
            {log_fn, add_sub, shift_fn, mux1_sel, mux2_sel[1]} = c[6:0];
            for (int m2 = 0; m2 < 2; m2++) begin
                mux2_sel[0] = m2[0];
                run(32'h0, 32'h0);
                run(32'hFFFFFFFF, 32'h1);
                run(32'h80000000, 32'h1F);
                run(32'h7FFFFFFF, 32'hFFFFFFFE);
                run(32'hF0F0AAAA, 32'hFF005555);
                for (int i = 0; i < 40; i++) run($urandom, $urandom);
            end
        end

        if (errors == 0) $display("[PASS] alu: all tests passed");
        else             $display("[FAIL] alu: %0d errors", errors);
        $finish;
    end
endmodule
