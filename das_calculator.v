// das_calculator.v
// This module sums the inputs from all microphones.

module das_calculator #(
    parameter NUM_MICS   = 24,
    parameter DATA_WIDTH = 16
) (
    input                       clk,
    // Input is a 2D packed array: 24 inputs, each 16 bits wide
    input      [NUM_MICS-1:0]   [DATA_WIDTH-1:0] mic_data_in,
    // Output needs to be wider to prevent overflow when summing
    output reg signed [DATA_WIDTH+4:0]           pixel_intensity
);

    // Internal variable to hold the sum
    reg signed [DATA_WIDTH+4:0] sum;

    // On every rising clock edge...
    always @(posedge clk) begin
        // ...add all the microphone inputs together.
        sum = 0; // Reset sum to zero at the start of the calculation
        for (integer i = 0; i < NUM_MICS; i = i + 1) begin
            // Cast the input to signed for proper arithmetic
            sum = sum + $signed(mic_data_in[i]);
        end
        
        // The intensity is the result of the sum.
        // In a final design, you'd square this value (sum * sum).
        pixel_intensity <= sum;
    end

endmodule