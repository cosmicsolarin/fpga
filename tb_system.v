// tb_system.v
// FINAL VERSION: Testbench with delay implementation.

`timescale 1ns / 1ps

module tb_system();

    // --- Parameters ---
    localparam NUM_MICS   = 24;
    localparam DATA_WIDTH = 16;
    localparam ADDR_WIDTH = 11;
    localparam CLK_PERIOD = 20;

    // --- Testbench Signals ---
    reg clk;
    reg we;
    reg [ADDR_WIDTH-1:0] base_addr; // Renamed from 'addr' for clarity

    // --- Wires ---
    wire [NUM_MICS-1:0] [DATA_WIDTH-1:0] audio_out_from_buffers;
    wire signed [DATA_WIDTH+4:0]         pixel_intensity_out;

    // --- Memories ---
    reg [DATA_WIDTH-1:0] test_vectors [0:NUM_MICS-1][0:2399];
    reg [DATA_WIDTH-1:0] mic_delays [0:NUM_MICS-1]; // ✅ NEW: To store delays

    // --- Instantiate the Calculator ---
    das_calculator #(.NUM_MICS(NUM_MICS))
    calculator_inst (
        .clk(clk),
        .mic_data_in(audio_out_from_buffers),
        .pixel_intensity(pixel_intensity_out)
    );

    // --- Instantiate 24 Audio Buffers ---
    wire [NUM_MICS-1:0] [DATA_WIDTH-1:0] data_in_for_buffers;
    wire [ADDR_WIDTH-1:0]                delayed_addrs [0:NUM_MICS-1]; // ✅ NEW: Individual addresses
    genvar i;
    generate
        for (i = 0; i < NUM_MICS; i = i + 1) begin : buffer_gen_loop
            assign data_in_for_buffers[i] = test_vectors[i][base_addr];
            // ✅ NEW: Calculate unique address for each buffer
            assign delayed_addrs[i] = base_addr - mic_delays[i];

            audio_buffer #(.DATA_WIDTH(DATA_WIDTH))
            buffer_inst (
                .clk(clk),
                .we(we),
                .addr(delayed_addrs[i]), // ✅ NEW: Connect unique address
                .data_in(data_in_for_buffers[i]),
                .data_out(audio_out_from_buffers[i])
            );
        end
    endgenerate

    // Clock generator
    initial begin
        clk = 0;
        forever #(CLK_PERIOD / 2) clk = ~clk;
    end

    // Main test logic
    initial begin
        $dumpfile("system_waveform.vcd");
        $dumpvars(0, tb_system);

        // Load audio data
        for (integer mic_idx = 0; mic_idx < NUM_MICS; mic_idx = mic_idx + 1) begin
            string filename;
            reg [DATA_WIDTH-1:0] temp_mem [0:2399];
            $sformat(filename, "mic_%0d_data.hex", mic_idx);
            $readmemh(filename, temp_mem);
            for (integer j = 0; j < 2400; j = j + 1) begin
                test_vectors[mic_idx][j] = temp_mem[j];
            end
        end
        $display("All audio hex files loaded.");

        // ✅ NEW: Load the delay file
        $readmemh("delays.hex", mic_delays);
        $display("Delay file loaded.");

        we <= 1; // Write Phase
        for (integer i = 0; i < 2048; i = i + 1) begin
            base_addr <= i;
            #CLK_PERIOD;
        end
        
        we <= 0; // Read/Calculate Phase
        $display("Write phase complete. Starting calculation with delays...");
        # (2 * CLK_PERIOD);

        for (integer i = 50; i < 150; i = i + 1) begin // Start later to avoid initial garbage
            base_addr <= i;
            #CLK_PERIOD;
            $display("Time = %d, Intensity = %h", i, pixel_intensity_out);
        end

        $display("Simulation finished.");
        $finish;
    end

endmodule