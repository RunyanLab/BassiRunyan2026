#!/bin/bash
# usage: run_rev.sh SUBJ DATE RAW_MOUSE_DIR [SYNC_DIR] [SUITE2P_DIR]   (reviewer sessions; writes straight to Bassi NWB)
S=$1; D=$2; RAW=$3; SYNC=$4; S2P=$5
M=$HOME/mnt; P="$M/Connie/from_Runyan4/ProcessedData/$S/$D"
XS=(); [ -n "$SYNC" ] && XS+=(--sync-dir "$SYNC"); [ -n "$S2P" ] && XS+=(--suite2p "$S2P")
O=sub-$S/sub-${S}_ses-${D//-/}_behavior+ophys.nwb; OUT="$M/Documents/Bassi NWB/$O"; mkdir -p "$(dirname "$OUT")"
source ~/nwbenv/bin/activate; cd ~/conv
python convert_session.py --processed "$P" --raw "$RAW" --subject $S --date $D \
  --metadata-dir "$M/Documents/GitHub/BassiRunyan2026/nwb_conversion" "${XS[@]}" $EXTRA --out "$OUT" 2>&1 \
  | grep -v Warning | grep -v _validate_on_set | tail -${TAILN:-25}
ls -la "$OUT"
