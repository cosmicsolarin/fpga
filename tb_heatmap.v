// tb_heatmap.v (Final Version)
`timescale 1ns / 1ps
module tb_heatmap();
    localparam NUM_MICS = 24, DATA_WIDTH = 16, NUM_PIXELS = 1024, CLK_PERIOD = 20;

    reg clk;
    reg [NUM_MICS-1:0] [DATA_WIDTH-1:0] audio_in_tb;
    wire [NUM_PIXELS-1:0] [DATA_WIDTH+4:0] heatmap_out_tb;

    reg [DATA_WIDTH-1:0] test_vectors [0:NUM_MICS-1][0:2399];
    integer time_step = 0;

    heatmap_generator #(.NUM_PIXELS(NUM_PIXELS))
    dut (.clk(clk), .audio_in(audio_in_tb), .heatmap_out(heatmap_out_tb));

    initial begin clk = 0; forever #(CLK_PERIOD / 2) clk = ~clk; end

    // Data feeder and main test sequence
initial begin
    integer total_cycles;
    integer file_handle; // ✅ NEW: File handle for writing output

    $dumpfile("heatmap_waveform.vcd"); $dumpvars(0, tb_heatmap);

    // Load all 24 hex files
    for (integer mic_idx = 0; mic_idx < NUM_MICS; mic_idx = mic_idx + 1) begin
        string filename; reg [DATA_WIDTH-1:0] temp_mem [0:2399];
        $sformat(filename, "mic_%0d_data.hex", mic_idx); $readmemh(filename, temp_mem);
        for (integer j=0; j<2400; j=j+1) test_vectors[mic_idx][j] = temp_mem[j];
    end
    $display("All audio hex files loaded.");

    total_cycles = 2500;
    for (integer i = 0; i < total_cycles; i = i + 1) begin
        @(posedge clk);
        if ((i % 250) == 0) $display("Progress: %d / %d", i, total_cycles);
    end

    $display("--- Final Pixel Intensities ---");
    $display("Pixel 0 Intensity:  %h", heatmap_out_tb[0]);
$display("Pixel 500 Intensity:  %h", heatmap_out_tb[500]);
$display("Pixel 1023 Intensity: %h", heatmap_out_tb[1023]);
    
    // ✅ NEW: Save the full heatmap data to a text file
    file_handle = $fopen("heatmap_output.txt", "w");
    for (integer p = 0; p < NUM_PIXELS; p = p + 1) begin
        // Write as a signed decimal number for easy Python processing
        $fdisplay(file_handle, "%d", $signed(heatmap_out_tb[p]));
    end
    $fclose(file_handle);
    $display("Heatmap data saved to heatmap_output.txt");

    $display("Simulation finished."); $finish;
end

    always @(posedge clk) begin
        for (integer mic_idx=0; mic_idx<NUM_MICS; mic_idx=mic_idx+1)
            audio_in_tb[mic_idx] <= test_vectors[mic_idx][time_step];
        time_step <= time_step + 1;
    end
endmodule