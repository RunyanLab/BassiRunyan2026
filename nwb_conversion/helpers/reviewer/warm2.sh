#!/bin/bash
# warm2.sh SUBJ DATE RAWDATEDIR : read inputs into the page cache, stopping after ~140 s; rerun until "DONE"
S=$1; D=$2; R=$3; P=~/mnt/Connie/from_Runyan4/ProcessedData/$S/$D; M=~/conv/warm_${S}_$D.done; touch $M
for f in $P/dff.mat $P/deconv/deconv.mat $P/alignment_info.mat $P/VR/*.mat $P/passive/*.mat $P/*velocity*.mat $P/suite2p/plane0/{F,Fneu,stat,iscell,ops}.npy "$R"/TSeries-*/*.xml; do
  grep -qxF "$f" $M && continue
  [ $SECONDS -gt 140 ] && { echo "partial: $(wc -l < $M) files"; exit 0; }
  case "$f" in *.xml) head -c 40000 "$f" > /dev/null;; *) cat "$f" > /dev/null;; esac
  echo "$f" >> $M
done
echo DONE $(wc -l < $M) files
