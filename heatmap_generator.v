// heatmap_generator.v (Final, Definitive Version)
module heatmap_generator #(
    parameter NUM_MICS   = 24,
    parameter NUM_PIXELS = 1024, // Use 1024 for the full run
    parameter DATA_WIDTH = 16,
    parameter ADDR_WIDTH = 11
) (
    input clk,
    input [NUM_MICS-1:0] [DATA_WIDTH-1:0] audio_in, 
    output [NUM_PIXELS-1:0] [DATA_WIDTH+4:0] heatmap_out
);

    reg  we;
    reg  [ADDR_WIDTH-1:0] base_addr;
    wire [NUM_MICS-1:0] [DATA_WIDTH-1:0] audio_out_from_buffers;
            
    // --- 1. Create ONE set of 24 audio buffers, shared by the whole system ---
    genvar m_buf;
    for (m_buf = 0; m_buf < NUM_MICS; m_buf = m_buf + 1) begin : shared_buffer_gen
        audio_buffer #(
            .DATA_WIDTH(DATA_WIDTH),
            .ADDR_WIDTH(ADDR_WIDTH)
        ) buffer_inst (
            .clk(clk), .we(we), .wr_addr(base_addr), 
            .rd_addr(base_addr), // Read address is a dummy here, we read memory directly
            .data_in(audio_in[m_buf]), 
            .data_out(audio_out_from_buffers[m_buf])
        );
    end

    // --- 2. Generate all 1024 Pixel Calculators in Parallel ---
    genvar p;
    generate
        for (p = 0; p < NUM_PIXELS; p = p + 1) begin : pixel_gen_loop
            
            // a. Get the unique delays for THIS pixel from the ROM
            wire [$clog2(NUM_PIXELS)-1:0] pixel_addr_wire = p;
            wire [NUM_MICS-1:0] [DATA_WIDTH-1:0] pixel_delays;

            delay_rom #(.NUM_PIXELS(NUM_PIXELS))
            delay_rom_inst (.pixel_addr(pixel_addr_wire), .delay_data(pixel_delays));
            
            // b. Apply unique delays by reading from the shared buffers at different offsets
            wire [NUM_MICS-1:0] [DATA_WIDTH-1:0] delayed_audio_for_pixel;
            genvar m_calc;
            for (m_calc = 0; m_calc < NUM_MICS; m_calc = m_calc + 1) begin
                // Use simulation-only hierarchical access to read from the shared buffer memory
                // at the correct delayed address. This is the key to the fix.
                assign delayed_audio_for_pixel[m_calc] = (we == 0) ? 
                    shared_buffer_gen[m_calc].buffer_inst.mem[base_addr - pixel_delays[m_calc]] : 16'd0;
            end
            
            // c. Instantiate the calculator for THIS pixel
            das_calculator #(.NUM_MICS(NUM_MICS))
            calculator_inst (
                .clk(clk),
                .mic_data_in(delayed_audio_for_pixel),
                .pixel_intensity(heatmap_out[p])
            );
        end
    endgenerate
    
    // --- 3. Simple controller to write new data into all buffers ---
    initial begin
      we <= 1;
      base_addr <= 32; // Start with an offset to avoid negative addresses initially
    end
    always @(posedge clk) begin
      if (we) base_addr <= base_addr + 1;
      if (base_addr == 2047) we <= 0;
    end
endmodule