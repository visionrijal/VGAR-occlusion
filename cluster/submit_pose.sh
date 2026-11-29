#!/bin/bash
# Pose-error sensitivity (POSE_LEVELS in vgar/common.py: 0.5cm/0.1deg ... 5cm/1deg) on the original RGB-D map
# and the occlusion-fine-tuned one. For each map M and level L:
#   features for all 8 scenes rendered from perturbed poses             (8 jobs)
#   clean-trained : train on clean M, test on M_poseL       tag pose_clean (all methods)
#   noise-trained : train and test on M_poseL                tag pose_noisy (U-Net)
#   + camera image: same, U-Net also sees the true-pose camera image     tag pose_cam
# 64 feature jobs + 192 folds.   Usage: bash cluster/submit_pose.sh
set -euo pipefail
source cluster/config.sh
L=$VGAR_WORK/logs; mkdir -p "$L"
acct=(--account="$SLURM_ACCOUNT" --partition="$SLURM_PARTITION" --parsable)
for m in rgbd rgbd_occ; do for lv in 1 2 3 4; do
  c=${m}_pose$lv; ids=()
  for s in "${SCENES[@]}"; do
    ids+=($(sbatch "${acct[@]}" -J "pf-$s-$c" -o "$L/pf-$s-$c-%j.out" --export=ALL,SCENE=$s,COND=$c cluster/jobs/pose_features.sbatch))
  done
  dep=$(IFS=:; echo "afterok:${ids[*]}")
  for t in "${SCENES[@]}"; do
    sbatch "${acct[@]}" --dependency="$dep" -t 02:00:00 -J "pc-$c-$t" -o "$L/pc-$c-$t-%j.out" \
      --export=ALL,COND=$m,TEST=$t,EXTRA="--test_cond $c --tag pose_clean" cluster/jobs/loso.sbatch >/dev/null
    sbatch "${acct[@]}" --dependency="$dep" -t 02:00:00 -J "pn-$c-$t" -o "$L/pn-$c-$t-%j.out" \
      --export=ALL,COND=$c,TEST=$t,EXTRA="--models unet --tag pose_noisy" cluster/jobs/loso.sbatch >/dev/null
    sbatch "${acct[@]}" --dependency="$dep" -t 02:00:00 -J "pk-$c-$t" -o "$L/pk-$c-$t-%j.out" \
      --export=ALL,COND=$c,TEST=$t,EXTRA="--models unet --feats all_cam --tag pose_cam" cluster/jobs/loso.sbatch >/dev/null
  done
  echo "$c: 8 feature jobs + 24 folds"
done; done
