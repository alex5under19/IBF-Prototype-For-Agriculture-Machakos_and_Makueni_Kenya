# ===========================================================================================================================================
# YOUR FOLDERS — machine-specific paths for the IBF pipeline
#
# The code in this repo contains no folder names from any one computer. Each person/user tells the
# pipeline where THEIR data lives, here:
#
#   1. Copy this file:         cp env.example.sh env.sh
#   2. Edit env.sh:            replace the /path/to/... values with your own folders
#   3. Load it:                source env.sh
#      (or add "source /full/path/to/env.sh" to ~/.bashrc so it loads in every terminal)
#
# env.sh is ignored by git, so the data folders never end up on GitHub. Do not edit or commit
# env.example.sh with your own paths; it is the template for everyone.
#
# run_pipeline.sh loads env.sh by itself. For Jupyter, load env.sh BEFORE starting it:
#   source env.sh
# ============================================================================================================================================

# REQUIRED — the project folder that holds data/ and outputs/.
# Leave the line commented out if data/ and outputs/ are inside this repo folder.
#export IBF_ROOT=/path/to/project
export IBF_ROOT=/home/forecast/OGELO/IBF_Final/Impact_Based_Forecasting_Prototype_For_Agriculture



# REQUIRED for the WRF ensembling stage only — the folder that holds the raw WRF runs
# (it must contain GHACOF/<COF number>/... and GHACOF_74/SOND_WRF_Data_2026/, see config.yaml).
#export IBF_WRF_RAW=/path/to/wrf_runs

export IBF_WRF_RAW=/home/forecast/OGELO



# OPTIONAL — a PROJ database to prefer over the Python environment's own (only if map
# projections fail). Leave commented out otherwise.
# export IBF_PROJ_DATA=/path/to/proj_data

# Example (ICPAC forecast server):
#   export IBF_ROOT=/home/<user>/OGELO/IBF_Pipeline/Impact_Based_Forecasting_Prototype_For_Agriculture
#   export IBF_WRF_RAW=/home/<user>/OGELO
