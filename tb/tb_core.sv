`timescale 1ns/1ps

module tb_core;
    logic clk;
    logic rst_n;

    // Instantiate your CPU core / module
    riscv_core u_dut (
        .clk   (clk),
        .rst_n (rst_n)
    );

    // Clock generation: 50 MHz clock (20ns period)
    always #10 clk = ~clk;

    initial begin
        // Dump waveform signals to GTKWave file
        $dumpfile("wave.vcd");
        $dumpvars(0, tb_core);

        // Initialize signals
        clk   = 0;
        rst_n = 0;

        // Release reset after 40 ns
        #40;
        rst_n = 1;

        // Run simulation for 1000 ns then stop
        #1000;
        $finish;
    end
endmodule