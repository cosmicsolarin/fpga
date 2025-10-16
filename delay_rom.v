// delay_rom.v
module delay_rom #(
    parameter NUM_PIXELS = 1024, // 32x32
    parameter NUM_MICS   = 24,
    parameter DATA_WIDTH = 16
) (
    input      [$clog2(NUM_PIXELS)-1:0] pixel_addr,
    output reg [NUM_MICS-1:0]           [DATA_WIDTH-1:0] delay_data
);
    // Memory to hold all delays
    reg [DATA_WIDTH-1:0] rom [0:(NUM_PIXELS*NUM_MICS)-1];

    initial begin
        $readmemh("full_delays_rom.hex", rom);
    end

    always @(*) begin
        // Read out all 24 delays for the requested pixel
        for (integer i = 0; i < NUM_MICS; i = i + 1) begin
            delay_data[i] = rom[pixel_addr * NUM_MICS + i];
        end
    end
endmodule