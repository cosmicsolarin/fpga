import numpy as np
import matplotlib.pyplot as plt

# --- Configuration ---
NUM_MICS = 24
GRID_X_POINTS = 32
GRID_Y_POINTS = 32
N_SAMPLES = 2400
FS = 48000
MIC_RADIUS = 0.1
SOURCE_POS = np.array([0.15, 0.2])
GRID_SIZE_X = 1.0
GRID_SIZE_Y = 1.0

# --- Helper function for 21-bit overflow ---
def to_signed_21bit(n):
    mask = 2**21
    return (n + 2**20) % mask - 2**20

# --- Load data from .hex files ---
print("Loading microphone data from .hex files...")
received_signals_int = np.zeros((N_SAMPLES, NUM_MICS), dtype=np.int16)
for i in range(NUM_MICS):
    filename = f"mic_{i}_data.hex"
    data_as_int = np.loadtxt(filename, dtype=str, converters=lambda x: int(x, 16))
    unsigned_array = np.array(data_as_int, dtype=np.uint16)
    signed_array = unsigned_array.astype(np.int16)
    received_signals_int[:, i] = signed_array
print("All microphone data loaded.")

# --- Beamformer Implementation ---
angles = np.linspace(0, 2 * np.pi, NUM_MICS, endpoint=False)
mic_positions = MIC_RADIUS * np.array([np.cos(angles), np.sin(angles)]).T
x_range = np.linspace(-GRID_SIZE_X / 2, GRID_SIZE_X / 2, GRID_X_POINTS)
y_range = np.linspace(-GRID_SIZE_Y / 2, GRID_SIZE_Y / 2, GRID_Y_POINTS)
heatmap = np.zeros((len(y_range), len(x_range)))

print("Processing beamformer with hardware constraints...")
for i, y in enumerate(y_range):
    for j, x in enumerate(x_range):
        current_point = np.array([x, y])
        distances = np.sqrt(np.sum((mic_positions - current_point)**2, axis=1))
        time_delays = distances / 343.0
        
        instantaneous_sum = np.zeros(N_SAMPLES, dtype=np.int64)
        for mic_idx in range(NUM_MICS):
            sample_shift = int(time_delays[mic_idx] * FS)
            aligned_signal = np.roll(received_signals_int[:, mic_idx], -sample_shift)
            instantaneous_sum += aligned_signal
            
        final_value_before_overflow = instantaneous_sum[-1]
        final_intensity = to_signed_21bit(final_value_before_overflow)
        heatmap[i, j] = final_intensity

print("Processing complete.")

# --- Visualization ---
plt.figure(figsize=(10, 8))

# Display the heatmap
im = plt.imshow(heatmap.T, cmap='hot', origin='lower',
                extent=[x_range.min(), x_range.max(), y_range.min(), y_range.max()])

plt.colorbar(im, label='Calculated Sound Intensity (Python mimicking Verilog)')
plt.title('Final Python Heatmap (Simulating Verilog Logic)', fontsize=16)
# ✅ FIXED LINES
plt.xlabel('X position (m)')
plt.ylabel('Y position (m)')

# ADDING MICROPHONES AND ACTUAL SOURCE
plt.scatter(mic_positions[:, 0], mic_positions[:, 1],
            color='cyan', edgecolors='k', s=80, label='Microphones', zorder=2)
plt.scatter(SOURCE_POS[0], SOURCE_POS[1],
            color='lime', marker='*', s=300, label='Actual Source', zorder=3)

plt.legend()
plt.grid(True, linestyle='--', alpha=0.6)

plt.show()