module data_mem (
    input logic clk,
    input logic mem_write,
    input logic [3:0] byte_en,
    input logic [31:0] addr,
    input logic [31:0] write_data,
    output logic [31:0] read_data
);

    parameter DEPTH = 256; // number of 32-bit words (256 words = 1 KB)

    logic [31:0] mem [DEPTH];

    // byte address -> word index (drop the bottom 2 bits)
    logic [$clog2(DEPTH)-1:0] word_addr;
    assign word_addr = addr[$clog2(DEPTH)+1:2];

    initial begin
        for (int i = 0; i < DEPTH; i++)
            mem[i] = 32'b0;
    end

    // combinational read: always returns the whole word
    assign read_data = mem[word_addr];

    // synchronous write, one enable per byte lane
    always_ff @(posedge clk) begin
        if (mem_write) begin
            if (byte_en[0]) mem[word_addr][7:0]   <= write_data[7:0];
            if (byte_en[1]) mem[word_addr][15:8]  <= write_data[15:8];
            if (byte_en[2]) mem[word_addr][23:16] <= write_data[23:16];
            if (byte_en[3]) mem[word_addr][31:24] <= write_data[31:24];
        end
    end

endmodule
