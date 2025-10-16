import numpy as np
import matplotlib.pyplot as plt

# --- Configuration ---
# These must match the parameters in your Verilog testbench and original Python sim
GRID_X_POINTS = 32
GRID_Y_POINTS = 32
OUTPUT_FILENAME = "heatmap_output.txt"

# ✅ NEW: Add physical geometry parameters to match your simulation
NUM_MICS = 24
MIC_RADIUS = 0.1 
SOURCE_POS = np.array([0.15, 0.2])
GRID_SIZE_X = 1.0
GRID_SIZE_Y = 1.0

# --- Main Script ---
print(f"Attempting to load data from {OUTPUT_FILENAME}...")

try:
    # Load the 1D data saved by the Verilog simulation
    heatmap_data_1d = np.loadtxt(OUTPUT_FILENAME, dtype=np.int64)
except FileNotFoundError:
    print(f"Error: '{OUTPUT_FILENAME}' not found.")
    print("Please run the Verilog simulation first to generate the data file.")
    exit()

# The data is a flat list, so we reshape it into a 2D grid
heatmap_grid = heatmap_data_1d.reshape((GRID_Y_POINTS, GRID_X_POINTS))

# Flip the grid to match the coordinate system if needed (optional)
# heatmap_grid = np.flipud(heatmap_grid)
# heatmap_grid = np.fliplr(heatmap_grid)

print("Data loaded successfully. Generating plot...")

# ✅ NEW: Define microphone positions for plotting
angles = np.linspace(0, 2 * np.pi, NUM_MICS, endpoint=False)
mic_positions = MIC_RADIUS * np.array([np.cos(angles), np.sin(angles)]).T
x_range = np.linspace(-GRID_SIZE_X / 2, GRID_SIZE_X / 2, GRID_X_POINTS)
y_range = np.linspace(-GRID_SIZE_Y / 2, GRID_SIZE_Y / 2, GRID_Y_POINTS)


# --- Plotting the Heatmap ---
plt.figure(figsize=(10, 8))

# ✅ MODIFIED: Use 'extent' to map the grid to physical coordinates
plt.imshow(heatmap_grid.T, cmap='hot', origin='lower',
           extent=[x_range.min(), x_range.max(), y_range.min(), y_range.max()])

plt.colorbar(label='Calculated Sound Intensity (from Verilog)')
plt.title('Final Heatmap from Verilog Simulation', fontsize=16)

# ✅ MODIFIED: Update labels to show physical units
plt.xlabel('X position (m)', fontsize=12)
plt.ylabel('Y position (m)', fontsize=12)

# ✅ NEW: Plot the microphones and the actual source location
plt.scatter(mic_positions[:, 0], mic_positions[:, 1],
            color='cyan', edgecolors='k', s=80, label='Microphones', zorder=2)
plt.scatter(SOURCE_POS[0], SOURCE_POS[1],
            color='lime', marker='*', s=300, label='Actual Source', zorder=3)

plt.legend()
plt.grid(True, linestyle='--' , alpha=0.6)

plt.show()