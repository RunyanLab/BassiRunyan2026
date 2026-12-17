#!/bin/bash
# one.sh SUBJ DATE : convert one reviewer session and check it; log to ~/conv/logs
S=$1; D=$2; M=$HOME/mnt; mkdir -p ~/conv/logs; L=~/conv/logs/${S}_$D.log
case $S in
  LD*) RAW=$M/Connie_data/$S; SY=""; S2="";;
  KN8-3L) RAW=$M/Connie/RawData/KN8-3L; SY=""; S2="";;
  KW-2-1L) RAW=$M/RawData--KW-2-1L; SY=$M/RawData--KW-2-1L/ClampX/$D; S2=$M/ProcessedData--KW-2-1L/$D/suite2p/plane0;;
esac
{ XML_CACHE=~/conv/xmlcache.json ~/conv/run_rev.sh $S $D "$RAW" "$SY" "$S2"
  F="$M/Documents/Bassi NWB/sub-$S/sub-${S}_ses-${D//-/}_behavior+ophys.nwb"
  [ -f "$F" ] && ~/nwbenv/bin/python ~/conv/qc_rev.py "$F" 2>&1 | grep -v Warn | grep -E "T-series|corridor trials|cells|sounds"
  [ -f "$F" ] && ~/nwbenv/bin/python ~/conv/check_rev.py "$F" $S/$D 2>&1 | grep -v Warn; } > $L 2>&1
grep -E "Error|assert|wrote|excluded|frame counts|ROI matching|T-series|r with|cells|not found|trials per" $L
