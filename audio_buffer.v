// audio_buffer.v (Final Dual-Port Version)
module audio_buffer #(
    parameter DATA_WIDTH = 16,
    parameter ADDR_WIDTH = 11
) (
    input                       clk,
    input                       we,          // Write Enable
    input      [ADDR_WIDTH-1:0] wr_addr,     // Write Address
    input      [ADDR_WIDTH-1:0] rd_addr,     // Read Address
    input      [DATA_WIDTH-1:0] data_in,
    output reg [DATA_WIDTH-1:0] data_out
);
    reg [DATA_WIDTH-1:0] mem [0:(2**ADDR_WIDTH)-1];

    always @(posedge clk) begin
        // Write Operation
        if (we) begin
            mem[wr_addr] <= data_in;
        end
        // Read Operation (always happens)
        data_out <= mem[rd_addr];
    end
endmodule