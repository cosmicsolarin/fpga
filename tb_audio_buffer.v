// tb_audio_buffer.v
// Testbench to verify the audio_buffer module.

`timescale 1ns / 1ps

module tb_audio_buffer();

    // Parameters for our test
    localparam DATA_WIDTH = 16;
    localparam ADDR_WIDTH = 11;
    localparam CLK_PERIOD = 20; // Clock period for a 50MHz clock

    // Testbench registers and wires
    reg                        clk;
    reg                        we;
    reg  [ADDR_WIDTH-1:0]      addr;
    reg  [DATA_WIDTH-1:0]      data_in;
    wire [DATA_WIDTH-1:0]      data_out;

    // This is the memory in the testbench that will hold the hex file data
    reg [DATA_WIDTH-1:0] test_vectors [0:2399]; // N_SAMPLES = 2400 from Python

    // Instantiate the Design Under Test (DUT)
    audio_buffer #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .clk(clk),
        .we(we),
        .addr(addr),
        .data_in(data_in),
        .data_out(data_out)
    );

    // Clock generator
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Main test sequence
initial begin
    // Waveform dump commands
    $dumpfile("waveform.vcd");
    $dumpvars(0, tb_audio_buffer);

    // Load data from hex file
    $readmemh("mic_0_data.hex", test_vectors);
    
    // Initialize inputs
    we      <= 0;
    addr    <= 0;
    data_in <= 0;
    
    # (2 * CLK_PERIOD); // Wait for a couple of cycles
    
    // --- 1. WRITE PHASE ---
    $display("Starting Write Phase...");
    for (integer i = 0; i < 2048; i = i + 1) begin
        we      <= 1; // Enable writing
        addr    <= i;
        data_in <= test_vectors[i];
        #CLK_PERIOD; // Wait for one clock cycle
    end
    
    // --- 2. READ PHASE ---
    $display("Starting Read Phase...");
    we <= 0; // IMPORTANT: Disable writing
    # (2 * CLK_PERIOD); // Wait a moment

    for (integer i = 0; i < 2048; i = i + 1) begin
        addr <= i; // Provide the address to read from
        #CLK_PERIOD; // Wait one clock cycle for the data to appear on data_out
    end
    
    $display("Simulation finished.");
    $finish;
end

endmodule