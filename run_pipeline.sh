#!/usr/bin/env bash
# Run the IBF notebooks headless, in dependency order.
#
#   ./run_pipeline.sh                run every stage except the ECMWF download
#   ./run_pipeline.sh ensemble       build the WRF forecast file from raw WRF runs (once per season, first)
#   ./run_pipeline.sh yield hazard   run only the named stages, in the order given
#   ./run_pipeline.sh pest_thresholds pests   pest IBF thresholds from the hindcast (~10-20 min), then the pest forecast
#   ./run_pipeline.sh water_thresholds water  crop water demand IBF levels from the hindcast, then the water forecast
#   ./run_pipeline.sh --list         list the stages
#
# Executed copies (with outputs) go to $IBF_ROOT/outputs/executed_notebooks/<stage>/.
# The notebooks in the repository are not modified.
#
# Run settings (season, county, files) come from config.yaml. Your own folders come from env.sh
# (copy env.example.sh to env.sh and edit it; loaded automatically). Environment variables:
#   IBF_CONFIG     config file to use                         (default: <repo>/config.yaml)
#   IBF_ROOT       overrides paths.root in the config     (default: the config's folder)
#   IBF_WRF_RAW    folder with the raw WRF runs           (needed by the ensemble stage)
#   IBF_PROJ_DATA  PROJ database to prefer                (optional)
#   IBF_KERNEL     Jupyter kernel name                        (default: ibf)
#   IBF_TIMEOUT    seconds allowed per cell, -1 = no limit    (default: -1)
#
# Example, another season:  IBF_CONFIG=configs/MAM2027.yaml ./run_pipeline.sh

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Machine-specific folders (IBF_ROOT, IBF_WRF_RAW, ...): env.sh, copied from env.example.sh
if [[ -f "$REPO_DIR/env.sh" ]]; then source "$REPO_DIR/env.sh"; echo "Loaded   : $REPO_DIR/env.sh"; fi
export IBF_CONFIG="$(realpath "${IBF_CONFIG:-$REPO_DIR/config.yaml}")"
[[ -f "$IBF_CONFIG" ]] || { echo "Config not found: $IBF_CONFIG"; exit 1; }
# paths.root: null = the folder holding the config; a relative path is taken relative to the config
IBF_ROOT="${IBF_ROOT:-$(python -c "import yaml,sys,os; r=(yaml.safe_load(open(sys.argv[1])).get('paths') or {}).get('root') or '.'; print(os.path.abspath(os.path.join(os.path.dirname(sys.argv[1]), r)))" "$IBF_CONFIG")}"
export IBF_ROOT
KERNEL="${IBF_KERNEL:-ibf}"
TIMEOUT="${IBF_TIMEOUT:--1}"
EXEC_DIR="$IBF_ROOT/outputs/executed_notebooks"

declare -A STAGES=(
  [ensemble]="Data_Processing_Manipulation/Ensembling_WRF_Forecast_Data.ipynb"
  [download]="Data_Processing_Manipulation/ECMWF_Data_Download.ipynb"
  [processing]="Data_Processing_Manipulation/ECMWF_Daily_Hindcast_Data_Processing.ipynb
                Data_Processing_Manipulation/Convert_WRF_Ensembled_Forecast_data_to_sub-county_csv.ipynb"
  [pest_thresholds]="Data_Processing_Manipulation/Pest_Risk_Return_Periods.ipynb"
  [water_thresholds]="Data_Processing_Manipulation/Crop_Water_Demand_Return_Periods.ipynb"
  [hazard]="Hazard_Information/Climate_Forecast_and_SPI_Information.ipynb"
  [exposure]="Exposure_Information/Processing_Beans_Maize_Crop_Land_Information.ipynb
              Exposure_Information/Rural_Population_Density_Exposure_Information.ipynb"
  [vulnerability]="Vulnerability_Indicators_Information/Vulnerability_Indicators_Processing.ipynb"
  [water]="Crop_Water_Demand_Estimation/Crop_Water_Demand_WRF_FAO56.ipynb"
  [pests]="Pest_Risk_Occurrence/Pest_Disease_Risk_Estimation.ipynb"
  [floods]="Flash_Floods_Risks_Estimation/Flash_Flood_conditions_Estimtations.ipynb"
  [statistical]="Statistical_Bean_Forecasting_Socio-economic/Yield_Forecasting_Part1_Data_Preparation_EDA.ipynb
                 Statistical_Bean_Forecasting_Socio-economic/Yield_Forecasting_Part2_Model_and_Prediction.ipynb"
  [yield]="Yield_Forecasting_and_Impacts/01_Study_Area_Setup.ipynb
           Yield_Forecasting_and_Impacts/02_Hazard_Exposure_SPI.ipynb
           Yield_Forecasting_and_Impacts/03_Yield_Forecast.ipynb
           Yield_Forecasting_and_Impacts/04_Yield_Impact_Assessment.ipynb
           Yield_Forecasting_and_Impacts/05_Population_Affected.ipynb"
)
DEFAULT_ORDER=(ensemble processing pest_thresholds water_thresholds hazard exposure vulnerability water pests floods statistical yield)
ALL_ORDER=(download "${DEFAULT_ORDER[@]}")

if [[ "${1:-}" == "--list" ]]; then
  for s in "${ALL_ORDER[@]}"; do
    echo "$s:"; for nb in ${STAGES[$s]}; do echo "    $nb"; done
  done
  echo; echo "Default run (no arguments): ${DEFAULT_ORDER[*]}  (ensemble and download only when named)"
  exit 0
fi

ORDER=("$@"); [[ ${#ORDER[@]} -eq 0 ]] && ORDER=("${DEFAULT_ORDER[@]}")
for s in "${ORDER[@]}"; do
  [[ -n "${STAGES[$s]+x}" ]] || { echo "Unknown stage '$s'. Use --list."; exit 1; }
done

echo "Config   : $IBF_CONFIG"
echo "IBF_ROOT : $IBF_ROOT"
echo "Kernel   : $KERNEL"
echo "Stages   : ${ORDER[*]}"
[[ -d "$IBF_ROOT/data" ]] || echo "WARNING: $IBF_ROOT/data not found — see data/README.md"

for s in "${ORDER[@]}"; do
  mkdir -p "$EXEC_DIR/$s"
  for nb in ${STAGES[$s]}; do
    echo; echo "=== [$s] $nb  ($(date '+%F %T'))"
    jupyter nbconvert --to notebook --execute \
      --ExecutePreprocessor.kernel_name="$KERNEL" \
      --ExecutePreprocessor.timeout="$TIMEOUT" \
      --output-dir "$EXEC_DIR/$s" \
      "$REPO_DIR/$nb"
  done
done
echo; echo "Done. Executed notebooks: $EXEC_DIR"
