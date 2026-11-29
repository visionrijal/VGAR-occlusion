#!/bin/bash
#SBATCH --gres=gpu:1
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
#SBATCH --time=00:45:00
# Features + exact object features rendered from a perturbed pose. Needs SCENE and COND (e.g. rgbd_pose2).
set -euo pipefail
cd "$SLURM_SUBMIT_DIR"; source cluster/config.sh
: "${SCENE:?}" "${COND:?}"
activate splatloc
python vgar/features.py "$SCENE" "$COND"
python vgar/obj_features.py "$SCENE" "$COND"
