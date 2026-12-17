#!/bin/bash
# usage: run1.sh pre|conv SUBJ DATE SRC(from_Runyan5|from_Runyan4) DRIVE
PH=$1; S=$2; D=$3; SRC=$4; DRV=$5
M=$HOME/mnt; P="$M/Connie/$SRC/ProcessedData/$S/$D"; S2P="$P/suite2p/plane0"; [ -d "$S2P" ] || S2P="$P/suite2p"; XS=(); [ -n "$6" ] && { S2P="$6"; XS=(--suite2p "$6"); }
if [ "$PH" = pre ]; then
  for f in "$P/dff.mat" "$P/deconv/deconv.mat" "$S2P/F.npy" "$S2P/Fneu.npy" "$S2P/stat.npy" "$S2P/iscell.npy" "$S2P/ops.npy" \
           "$P/alignment_info.mat" "$P/context_info.mat" "$P"/VR/*.mat "$P"/passive/*.mat "$P"/red_variables/*.mat; do
    [ -f "$f" ] && { s=$(date +%s); cat "$f" > /dev/null; echo "$(basename "$f") $(( $(date +%s)-s ))s"; }
  done
  exit
fi
source ~/nwbenv/bin/activate; cd "$M/BassiRunyan2026/nwb_conversion"
mkdir -p ~/nwb_out/sub-$S; O=sub-$S/sub-${S}_ses-${D//-/}_behavior+ogen+ophys.nwb
mkdir -p "$M/Bassi NWB/sub-$S"; OUT="$M/Bassi NWB/$O"
[ "$DIRECT" = 1 ] || OUT=~/nwb_out/$O
python convert_session.py --processed "$P" --raw "$M/$DRV/$S" --subject $S --date $D --metadata-dir . "${XS[@]}" $EXTRA --out "$OUT" 2>&1 | grep -v Warning | grep -v _validate_on_set | tail -25 || exit 1
[ -f "$OUT" ] || exit 1
if [ "$DIRECT" != 1 ]; then cp ~/nwb_out/$O "$M/Bassi NWB/$O" && cmp ~/nwb_out/$O "$M/Bassi NWB/$O" && echo COPIED $(ls -la ~/nwb_out/$O | awk '{print $5}') && rm ~/nwb_out/$O; fi
python ~/check_mi.py "$M/Bassi NWB/$O" "$S/$D" 2>&1 | grep -v Warn
