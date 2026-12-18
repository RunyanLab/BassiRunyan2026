"""Fix passive_corridor trial flags in the reviewer NWB files (2026-12-18).

Why: the corridor pooling bug (claude/release_code_bug_fixes_handoff.md, bug 3a) blanked good_trial of
"spinning" trials in passive_corridor/imaging.mat and re-saved imaging_og.mat on every run, with trials picked
by the wrong numbering. The converter took excluded_as_spinning from the blanked imaging.mat and good_trial
from imaging_og.mat, so both columns are wrong for passive_corridor trials. The trial rows are right
(every trial with a frame_id; the blanking cleared good_trial only).

Correct values (as the fixed pool_activity_sounds_vr_and_passive_corridor.m does):
  good_trial           = True for every corridor trial with a frame_id whose good_trial was blanked (restored),
                         else the saved value;
  excluded_as_spinning = trial in the fixed detection list (corridor_spinning_and_restored_trials.mat,
                         15 sessions in params.info_passive_corridor order).
Corridor sessions outside that list (KN8-3L 2026-08-03) keep good_trial as saved and excluded_as_spinning False.

Also writes nwb_conversion/corridor_spinning_trials.csv (read by convert_session.py --metadata-dir).

Usage: fix_corridor_spinning.py --processed-root <Connie/from_Runyan4/ProcessedData> --nwb-dir <Bassi NWB>
       --spin-mat <.../corridor_spinning_and_restored_trials.mat> --config <config/experiment_config.m>
       [--write] [--log <csv>]      (without --write: dry run, nothing is changed)
"""
import argparse, csv, glob, os, re, sys
import numpy as np, h5py, scipy.io as sio
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from convert_session import lm

DESC_EX = ("passive_corridor trial classified as spinning by the fixed spinning detection of the paper's "
           "corridor analysis (pool_activity_sounds_vr_and_passive_corridor.m, fixed 2026-12-16: detect_spinning_trials "
           "on trials with sounds, imaging-index numbering); such trials are left out of the corridor analysis. "
           "False elsewhere, and False for every trial of a corridor session not in that analysis. "
           "(Corrected 2026-12-18: earlier versions of this file took it from a passive_corridor/imaging.mat whose "
           "good_trial had been blanked repeatedly by a pipeline bug.)")
DESC_GOOD = ("trial passed the pipeline's quality check (good_trial). passive_corridor trials: True for every trial "
             "with imaging frames (good_trial blanked by an earlier pipeline bug restored, as the fixed analysis does; "
             "corrected 2026-12-18)")


def corridor_sessions(config):
    txt = open(config).read()
    blk = re.search(r"function info = get_info_params_passive_corridor\(\)(.*?)\n\s*info\.sound_type", txt, re.S).group(1)
    return [m.replace("\\", "/") for m in re.findall(r"'([^']+\\\d{4}-\d\d-\d\d)'", blk)]


def main():
    ap = argparse.ArgumentParser()
    for a in ["--processed-root", "--nwb-dir", "--spin-mat", "--config"]:
        ap.add_argument(a, required=True)
    ap.add_argument("--write", action="store_true")
    ap.add_argument("--log", default=None)
    ap.add_argument("--csv-out", default=None)
    A = ap.parse_args()
    sess = corridor_sessions(A.config)
    m = sio.loadmat(A.spin_mat, squeeze_me=True)
    spin = [set(np.atleast_1d(x).astype(int).tolist()) for x in m["spinning_trial_nums"]]
    rest = [set(np.atleast_1d(x).astype(int).tolist()) for x in m["restored_trials"]]
    assert len(sess) == len(spin) == 15, (len(sess), len(spin))
    spin_by = {s: spin[i] for i, s in enumerate(sess)}
    if A.csv_out:
        with open(A.csv_out, "w", newline="") as f:
            w = csv.writer(f)
            w.writerow(["subject_id", "session_date", "spinning_trial_index_in_context"])
            for s in sess:
                for t in sorted(spin_by[s]):
                    w.writerow(s.split("/") + [t])
                if not spin_by[s]:
                    w.writerow(s.split("/") + [""])   # analysed session with no spinning trial
    log = []
    for f in sorted(glob.glob(os.path.join(A.nwb_dir, "sub-*", "*behavior+ophys.nwb"))):
        mo = re.search(r"sub-([^_/]+)_ses-(\d{4})(\d\d)(\d\d)_", os.path.basename(f))
        key = f"{mo.group(1)}/{mo.group(2)}-{mo.group(3)}-{mo.group(4)}"
        with h5py.File(f, "r") as h:
            T = h["intervals/trials"]
            ctx = np.array([c.decode() if isinstance(c, bytes) else c for c in T["context"][:]])
            cm = ctx == "passive_corridor"
            if not cm.any():
                continue
            old_ex = T["excluded_as_spinning"][:]; old_gt = T["good_trial"][:]; idx = T["trial_index_in_context"][:]
        im = np.atleast_1d(lm(os.path.join(A.processed_root, key, "passive_corridor", "imaging.mat"), "imaging"))
        has_f = np.array([np.size(t.frame_id) > 0 for t in im])
        empty = np.array([np.size(t.good_trial) == 0 for t in im])
        gval = np.array([np.size(t.good_trial) > 0 and int(t.good_trial) == 1 for t in im])
        restore = set((np.where(empty & has_f)[0] + 1).tolist())
        new_ex, new_gt = old_ex.copy(), old_gt.copy()
        analysed = key in spin_by
        if analysed:
            i_ = sess.index(key)
            assert restore == rest[i_], (key, sorted(restore ^ rest[i_]))
            rows = set(idx[cm].tolist())
            assert spin_by[key] <= rows, (key, sorted(spin_by[key] - rows))
        for r in np.where(cm)[0]:
            k = int(idx[r])
            new_ex[r] = analysed and k in spin_by[key]
            new_gt[r] = True if (analysed and k in restore) else bool(gval[k - 1])
        # trials not restored keep their saved value: check the NWB agrees with imaging.mat there
        for r in np.where(cm)[0]:
            k = int(idx[r])
            if not (analysed and k in restore):
                assert bool(old_gt[r]) == bool(gval[k - 1]) or k in restore, (key, k)
        d_ex = int((new_ex[cm] != old_ex[cm]).sum()); d_gt = int((new_gt[cm] != old_gt[cm]).sum())
        print(f"{key:20s} corridor trials {cm.sum():3d} | excluded {int(old_ex[cm].sum()):2d} -> {int(new_ex[cm].sum()):2d} "
              f"| good {int(old_gt[cm].sum()):3d} -> {int(new_gt[cm].sum()):3d} | changed rows ex {d_ex} gt {d_gt}"
              + ("" if analysed else "  (not in corridor analysis)"))
        for r in np.where(cm)[0]:
            log.append([key, int(idx[r]), bool(old_ex[r]), bool(new_ex[r]), bool(old_gt[r]), bool(new_gt[r])])
        if A.write:
            with h5py.File(f, "r+") as h:
                T = h["intervals/trials"]
                T["excluded_as_spinning"][:] = new_ex
                T["good_trial"][:] = new_gt
                T["excluded_as_spinning"].attrs["description"] = DESC_EX
                T["good_trial"].attrs["description"] = DESC_GOOD
            with h5py.File(f, "r") as h:
                T = h["intervals/trials"]
                assert np.array_equal(T["excluded_as_spinning"][:], new_ex) and np.array_equal(T["good_trial"][:], new_gt)
    if A.log:
        with open(A.log, "w", newline="") as f:
            w = csv.writer(f)
            w.writerow(["session", "trial_index_in_context", "excluded_old", "excluded_new", "good_old", "good_new"])
            w.writerows(log)
    tot = np.array([r[2:] for r in log], dtype=int).sum(0)
    print(f"total corridor trials {len(log)}: excluded {tot[0]} -> {tot[1]}, good {tot[2]} -> {tot[3]}"
          + ("" if A.write else "   [dry run: nothing written]"))


if __name__ == "__main__":
    main()
