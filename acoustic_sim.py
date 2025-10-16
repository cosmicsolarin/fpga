import numpy as np
import matplotlib.pyplot as plt

# --- 1. Simulation Setup: Define Constants and Parameters ---

# Physical constants
C = 343.0  # Speed of sound in air (m/s)

# Signal properties
FS = 48000  # Sampling frequency (Hz)
DURATION = 0.05  # 50 ms duration for the signal
N_SAMPLES = int(FS * DURATION)
FREQ_SOURCE = 2000  # Frequency of the sound source (Hz)

# Microphone array setup
NUM_MICS = 24
MIC_RADIUS = 0.1  # 10 cm radius for a circular array

# Analysis grid setup (for the final heatmap)
GRID_RESOLUTION = 0.02  # 2 cm per pixel
GRID_SIZE_X = 1.0  # Grid spans from -0.5m to 0.5m
GRID_SIZE_Y = 1.0

# --- 2. Define Virtual Geometry: Mics and Source ---

# Create a circular microphone array centered at (0,0)
angles = np.linspace(0, 2 * np.pi, NUM_MICS, endpoint=False)
mic_positions = MIC_RADIUS * np.array([np.cos(angles), np.sin(angles)]).T

# Place a sound source somewhere in the virtual space
source_pos = np.array([0.15, 0.2])

# --- 3. Generate Simulated Microphone Signals ---

# Create a time vector for our signal
t = np.linspace(0, DURATION, N_SAMPLES, endpoint=False)

# Generate a base sine wave for the sound source
source_signal = np.sin(2 * np.pi * FREQ_SOURCE * t)

# Calculate the distance from the source to each microphone
distances = np.sqrt(np.sum((mic_positions - source_pos)**2, axis=1))

# Calculate the time delay for the sound to reach each microphone
time_delays = distances / C

# Create the final received signals for each microphone
# Each column in this matrix represents a signal from one microphone
received_signals = np.zeros((N_SAMPLES, NUM_MICS))

for i in range(NUM_MICS):
    # Calculate the sample shift for the delay
    sample_shift = int(time_delays[i] * FS)
    
    # Create the delayed signal by rolling the source signal
    delayed_signal = np.roll(source_signal, sample_shift)
    
    # Add a little bit of random noise to make it more realistic
    noise = np.random.randn(N_SAMPLES) * 0.1
    
    received_signals[:, i] = delayed_signal + noise
    
    # Zero out the beginning of the signal before the sound arrives
    received_signals[:sample_shift, i] = noise[:sample_shift]


# --- 4. Implement the Delay-and-Sum Beamformer ---

# Create the grid of points (pixels) to scan
x_range = np.arange(-GRID_SIZE_X / 2, GRID_SIZE_X / 2, GRID_RESOLUTION)
y_range = np.arange(-GRID_SIZE_Y / 2, GRID_SIZE_Y / 2, GRID_RESOLUTION)
heatmap = np.zeros((len(y_range), len(x_range)))

print("Processing beamformer... This may take a moment.")

# Iterate over every pixel in our virtual map
for i, y in enumerate(y_range):
    for j, x in enumerate(x_range):
        current_point = np.array([x, y])
        
        # For this point, calculate the *hypothesized* delays
        distances_to_point = np.sqrt(np.sum((mic_positions - current_point)**2, axis=1))
        time_delays_to_point = distances_to_point / C
        
        # Align the signals based on these hypothesized delays
        summed_signal = np.zeros(N_SAMPLES)
        for mic_idx in range(NUM_MICS):
            sample_shift = int(time_delays_to_point[mic_idx] * FS)
            
            # Shift the received signal *back in time* to align it
            aligned_signal = np.roll(received_signals[:, mic_idx], -sample_shift)
            summed_signal += aligned_signal
            
        # Calculate the power of the summed signal (the intensity of our pixel)
        # If the hypothesized delays were correct, the signals added constructively
        # and the power will be high.
        pixel_intensity = np.sum(summed_signal**2)
        heatmap[i, j] = pixel_intensity

print("Processing complete.")
# Flip the heatmap vertically for correct orientation in imshow
heatmap = np.flipud(heatmap)

# --- 5. Visualize the Results ---

plt.figure(figsize=(10, 8))
plt.imshow(
    heatmap,
    extent=[-GRID_SIZE_X/2, GRID_SIZE_X/2, -GRID_SIZE_Y/2, GRID_SIZE_Y/2],
    cmap='hot'
)
plt.colorbar(label='Sound Intensity')

# Plot microphone and source positions for context
plt.scatter(mic_positions[:, 0], mic_positions[:, 1], c='cyan', marker='o', label='Microphones')
plt.scatter(source_pos[0], source_pos[1], c='lime', marker='*', s=200, label='Actual Source')

plt.title('Acoustic Camera Heatmap Simulation')
plt.xlabel('X position (m)')
plt.ylabel('Y position (m)')
plt.legend()
plt.grid(True, linestyle='--', alpha=0.6)
plt.axis('equal')
plt.show()

# --- 6. Export Data for Verilog Simulation ---

print("\nExporting signals for Verilog testbench...")

# Choose a bit depth for our fixed-point representation (16-bit is common)
BIT_DEPTH = 16
MAX_INT_VALUE = 2**(BIT_DEPTH - 1) - 1

# Normalize the signals to be between -1 and 1 to prevent overflow
max_abs_val = np.max(np.abs(received_signals))
normalized_signals = received_signals / max_abs_val

# Convert the normalized floating-point signals to 16-bit signed integers
integer_signals = np.round(normalized_signals * MAX_INT_VALUE).astype(np.int16)

# Save each microphone's data to a separate text file in hexadecimal format
for i in range(NUM_MICS):
    filename = f"mic_{i}_data.hex"
    with open(filename, "w") as f:
        for sample in integer_signals[:, i]:
            # Convert the integer to a 16-bit hex string (e.g., 0A3F)
            hex_value = format(int(sample) & 0xFFFF, '04x')
            f.write(f"{hex_value}\n")
            
print(f"Successfully exported data for {NUM_MICS} microphones to .hex files.")

# --- 7. Calculate and Export Delays for Verilog ---

print("\nCalculating and exporting delays for Verilog testbench...")

# Let's target the original sound source to verify our logic
target_point = source_pos 

# Calculate the distance from the target point to each microphone
distances_to_target = np.sqrt(np.sum((mic_positions - target_point)**2, axis=1))

# Calculate the time delays
time_delays_to_target = distances_to_target / C

# Convert time delays to integer sample shifts
sample_delays = np.round(time_delays_to_target * FS).astype(int)

# --- Sanity Check: Center the Delays ---
# The delays are currently all positive. It's better to make the 
# microphone that hears the sound first have a delay of 0.
# This prevents reading from a negative address in Verilog.
sample_delays -= np.min(sample_delays)

# Save the delays to a hex file for the testbench to read
with open("delays.hex", "w") as f:
    for delay in sample_delays:
        # Save as a 16-bit hex value
        hex_value = format(delay & 0xFFFF, '04x')
        f.write(f"{hex_value}\n")

print(f"Successfully exported {len(sample_delays)} sample delays to delays.hex.")
print("Sample Delays (in samples):", sample_delays)

# --- 8. Generate Full Delay ROM for Verilog Heatmap ---

print("\nGenerating full Delay ROM for Verilog heatmap...")

GRID_X_POINTS = 32 # Let's create a 32x32 heatmap
GRID_Y_POINTS = 32
x_range_rom = np.linspace(-GRID_SIZE_X / 2, GRID_SIZE_X / 2, GRID_X_POINTS)
y_range_rom = np.linspace(-GRID_SIZE_Y / 2, GRID_SIZE_Y / 2, GRID_Y_POINTS)

# This will store all delays: 32*32 pixels * 24 mics
full_delay_list = []

for y in y_range_rom:
    for x in x_range_rom:
        target_point = np.array([x, y])
        
        # Calculate distances and time delays for the current pixel
        distances = np.sqrt(np.sum((mic_positions - target_point)**2, axis=1))
        time_delays = distances / C
        sample_delays = np.round(time_delays * FS).astype(int)
        
        # Center the delays to avoid negative offsets
        sample_delays -= np.min(sample_delays)
        
        full_delay_list.append(sample_delays)

# Flatten the list and save to a single hex file
with open("full_delays_rom.hex", "w") as f:
    for pixel_delays in full_delay_list:
        for delay in pixel_delays:
            hex_value = format(delay & 0xFFFF, '04x')
            f.write(f"{hex_value}\n")

print(f"Successfully exported {GRID_X_POINTS*GRID_Y_POINTS*NUM_MICS} delay values to full_delays_rom.hex")