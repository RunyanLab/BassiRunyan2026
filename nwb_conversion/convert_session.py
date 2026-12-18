"""Convert one Bassi et al. (Runyan Lab) imaging session to NWB (processed data only).

Usage:
    python convert_session.py --processed <ProcessedData/MOUSE/DATE> --subject MOUSE --date YYYY-MM-DD
                              --metadata-dir <dir with subjects.csv, sessions.csv> --out <output.nwb>
                              [--raw <RawData/MOUSE>]

Inputs (all in the session's ProcessedData folder, written by Connie's MATLAB pipeline):
    suite2p/{stat,iscell,F,Fneu,ops}.npy   ROI masks, raw fluorescence, reference images
    dff.mat, deconv/deconv.mat             dF/F and OASIS deconvolved activity (kept cells x frames)
    red_variables/{pyr,mcherry,tdtom}_cells.mat   cell-type labels (1-based, into kept cells)
    alignment_info.mat                     per T-series frame times (ms, WaveSurfer clock)
    context_info.mat                       which T-series belong to VR / passive / spont
    VR/imaging.mat, passive/imaging.mat    trialized structures (trial info, VR movement)
    VR/vr_sound_frames.mat, passive/passive_frames.mat   sound presentations
    context_stim/updated/{bad_frames,exp,nonexp}.mat     LED events (photostim / zero-power control)
    velocity_vector.mat, velocity_smooth.mat, corrected_velocity.mat   ball running

Output naming (DANDI layout): sub-<MOUSE>/sub-<MOUSE>_ses-<YYYYMMDD>_behavior+ogen+ophys.nwb
(dandi organize orders the modality suffixes alphabetically).

Timing: frame times within each T-series come from the WaveSurfer sync file. When --raw is given,
each .abf file's recording start time places the T-series on one session clock, and imaging settings
(laser wavelength, pixel size, objective, zoom) are read from the PrairieView XML headers. If a session's
WaveSurfer folder is missing, T-series starts come from the XML headers (1 s resolution;
tseries.start_source = prairieview_xml). Without --raw, T-series are placed back to back (1 frame apart)
and the file says so (tseries.start_is_provisional). An ABF renamed after processing is found by its
leading index and sweep number.

Excluded cells: when dff.mat has fewer rows than Suite2p iscell ROIs, rows are matched exactly against
dff_no_excluded.mat (when it has one row per iscell ROI); otherwise each dff row is matched to the Suite2p
ROI (any ROI, iscell or not) whose F - 0.7 Fneu correlates best (must be one-to-one and in Suite2p order).
A dff row with no finite values takes the one iscell ROI left between its matched neighbours.

--dff-truncated-end: for sessions whose dff.mat is the first N frames of the recording (the end of the
session dropped, e.g. HA2-1L 2023-05-05), the file covers the dF/F frames only and
tseries.n_frames_not_in_dff records what was left out. Check that dff.mat is a prefix before using it.

Reviewer (irrelevant-sound) sessions, 2026 (LD1-00, LD2-1L, LD5-00, KN8-3L, KW-2-1L; added Dec 15, 2026), are
detected by a VR folder without context_info.mat:
  - MATLAB v7.3 (HDF5) files are read with loadmat73 (same shapes as scipy.io.loadmat squeeze_me).
  - Contexts come from the sync file names: *corridor* / passive_01* -> passive_corridor, *VR* -> active,
    other passive* -> passive. VR and corridor trial frame ids are per T-series of their context (file_num
    counts that context's T-series); passive ids are session-wide. A block processed like passive sounds
    (session-wide ids, e.g. KN8-3L 2026-08-03's corridor without ViRMEn files) is detected and has no movement.
  - Conditions: 1/2 relevant sound alone (left/right), 3/4 with the irrelevant sound added, 5 irrelevant alone
    (passive). sound_presentations gets sound_type and trial_index_in_context; trials get excluded_as_spinning
    (from corridor_spinning_trials.csv in --metadata-dir, the fixed analysis's list; fixed 2026-12-18 -- the saved
    imaging.mat / imaging_og.mat had good_trial blanked repeatedly by a pipeline bug, so corridor good_trial is restored).
  - No LED events: the file has no ogen part (name ..._behavior+ophys.nwb).
  - --sync-dir: Clampex ABFs (KW-2-1L) hold one externally triggered sweep per T-series; each sweep's start is
    read from the ABF synch array. Gap-free WaveSurfer files (mode 3) are unaffected.
  - T-series folders renamed after acquisition: the folder's own XML is used (XML_CACHE env var: a JSON
    {folder: xml} map, for slow shares).
  - Equal dF/F and iscell row counts with non-finite dF/F rows: the direct row -> iscell mapping is used when it
    verifies by trace correlation. Cells in none of the red_variables lists are 'unassigned'.
  - --passive-frame-offset: passive/imaging.mat made before other T-series were added (KN8-3L 2026-07-29: 20000).
"""
import argparse, csv, glob, os, uuid, datetime as dt
from zoneinfo import ZoneInfo
import numpy as np, scipy.io as sio
from hdmf.backends.hdf5 import H5DataIO
from pynwb import NWBFile, NWBHDF5IO, TimeSeries
from pynwb.file import Subject
from pynwb.ophys import (OpticalChannel, ImageSegmentation, RoiResponseSeries, Fluorescence,
                         DfOverF, ImagingPlane)
from pynwb.base import Images
from pynwb.image import GrayscaleImage
from pynwb.behavior import BehavioralTimeSeries, Position, SpatialSeries, CompassDirection
from pynwb.ogen import OptogeneticStimulusSite
from pynwb.epoch import TimeIntervals

TZ = ZoneInfo("America/New_York")
CONTEXTS = ["active", "passive", "spontaneous"]   # context_info order: VR, passive, spont


def lm(path, var=None):
    try:
        m = sio.loadmat(path, squeeze_me=True, struct_as_record=False,
                        variable_names=[var] if var else None)
    except NotImplementedError:   # MATLAB v7.3 (HDF5) file
        return loadmat73(path, var)
    return m[var] if var else {k: v for k, v in m.items() if not k.startswith("__")}


def mat_shape(path):
    """Shape of the first variable of a .mat file (v5 or v7.3), without loading it."""
    try:
        return tuple(sio.whosmat(path)[0][1])
    except (NotImplementedError, ValueError):
        import h5py
        with h5py.File(path, "r") as f:
            k = [k for k in f.keys() if not k.startswith("#")][0]
            return tuple(f[k].shape[::-1])


# ---- MATLAB v7.3 reader: same shapes as loadmat(squeeze_me=True, struct_as_record=False) ----
class MatStruct:
    _fieldnames = ()


def _h5_ds(f, d):
    import h5py
    cls = d.attrs.get("MATLAB_class", b"")
    cls = cls.decode() if isinstance(cls, bytes) else cls
    if d.attrs.get("MATLAB_empty", 0):
        return np.array([]) if cls != "char" else ""
    if d.dtype == h5py.ref_dtype:
        v = d[()]
        out = np.empty(v.shape, dtype=object)
        for idx in np.ndindex(v.shape):
            out[idx] = _h5_obj(f, f[v[idx]])
        out = np.squeeze(out.T)
        return out[()] if out.ndim == 0 else out
    v = d[()]
    if cls == "char":
        a = np.asarray(v).T
        if a.ndim == 2 and a.shape[0] > 1:
            return np.array(["".join(map(chr, r)).rstrip("\x00") for r in a], dtype=object)
        return "".join(map(chr, np.ravel(a)))
    if cls == "logical":
        v = v.astype(bool)
    a = np.squeeze(np.asarray(v).T)
    return a[()] if a.ndim == 0 else a


def _h5_obj(f, o):
    import h5py
    if isinstance(o, h5py.Dataset):
        return _h5_ds(f, o)
    keys = [k for k in o.keys() if not k.startswith("#")]
    if keys and all(isinstance(o[k], h5py.Dataset) and o[k].dtype == h5py.ref_dtype
                    and "MATLAB_class" not in o[k].attrs for k in keys):   # struct array
        refs = {k: o[k][()] for k in keys}
        out = np.empty(refs[keys[0]].shape, dtype=object)
        for idx in np.ndindex(out.shape):
            st = MatStruct()
            for k in keys:
                setattr(st, k, _h5_obj(f, f[refs[k][idx]]))
            st._fieldnames = tuple(keys)
            out[idx] = st
        out = np.squeeze(out.T)
        return out[()] if out.ndim == 0 else out
    st = MatStruct()
    for k in keys:
        setattr(st, k, _h5_obj(f, o[k]))
    st._fieldnames = tuple(keys)
    return st


def loadmat73(path, var=None):
    import h5py
    with h5py.File(path, "r") as f:
        if var is not None:
            return _h5_obj(f, f[var])
        return {k: _h5_obj(f, f[k]) for k in f.keys() if not k.startswith("#")}


def tseries_xml(raw_date_dir, name):
    """PrairieView XML of a T-series folder. Some folders were renamed after acquisition, so the files inside
    keep the original prefix: take the folder's own XML (the one with a matching .env), not <folder>.xml."""
    d = os.path.join(raw_date_dir, name)
    x = os.path.join(d, name + ".xml")
    if os.path.exists(x):
        return x
    cache = os.environ.get("XML_CACHE")   # {folder: xml path}, built ahead for slow network shares (listing a
    if cache and os.path.exists(cache):   # 20,000-file T-series folder there takes ~10 s)
        import json
        c_ = json.load(open(cache))
        if d in c_:
            return c_[d] or None
    hits = [p for p in glob.glob(os.path.join(d, "*.xml")) if os.path.exists(p[:-4] + ".env")]
    return hits[0] if len(hits) == 1 else None


def abf_sweep_starts(path):
    """Start time (s after the file's start) of each sweep of an episodic ABF2 file, from its synch array."""
    import struct, pyabf
    a = pyabf.ABF(path, loadData=False)
    with open(path, "rb") as f:
        f.seek(316)   # ABF2 section map: SynchArraySection
        blk, nbytes, n = struct.unpack("<IIq", f.read(16))
        if n == 0:
            return np.array([])
        f.seek(blk * 512)
        raw = np.frombuffer(f.read(nbytes * n), dtype="<i4").reshape(n, nbytes // 4)
    unit = a._protocolSection.fSynchTimeUnit   # microseconds per tick; 0 = samples summed over channels
    st = raw[:, 0].astype(float)
    return st * unit * 1e-6 if unit else st / (a.dataRate * a.channelCount)


def reviewer_context(sync_id):
    """Context of a reviewer-cohort T-series from its sync file name (no context_info.mat in these sessions)."""
    s = str(sync_id).lower()
    if "corridor" in s or s.startswith("passive_01"):
        return "passive_corridor"
    if "vr" in s:
        return "active"
    if "passive" in s:
        return "passive"
    return "unknown"


def gz(a, chunks=None):
    return H5DataIO(a, compression="gzip", compression_opts=4, chunks=chunks if chunks else True)


TMP = None  # scratch dir for frames x cells float32 copies (keeps memory low on small machines)


def big(a_cells_by_frames, name, chunks):
    """Write a (cells x frames) array to a float32 (frames x cells) memmap and return an iterator
    that hdmf writes in blocks, so the whole matrix is never held twice in memory."""
    from hdmf.data_utils import DataChunkIterator
    path = os.path.join(TMP, name + ".npy")
    mm = np.lib.format.open_memmap(path, mode="w+", dtype=np.float32,
                                   shape=(a_cells_by_frames.shape[1], a_cells_by_frames.shape[0]))
    step = 20000
    for i in range(0, mm.shape[0], step):
        mm[i:i + step] = np.asarray(a_cells_by_frames[:, i:i + step], dtype=np.float32).T
    mm.flush()
    del mm
    ro = np.load(path, mmap_mode="r")   # h5py streams the memmap; much faster than a per-row iterator
    log(f"prepared {name} {ro.shape}")
    return H5DataIO(ro, compression="gzip", compression_opts=4, chunks=chunks)


_T0 = None


def log(msg):
    import time, sys
    global _T0
    _T0 = _T0 or time.time()
    print(f"  [{time.time() - _T0:6.1f}s] {msg}", file=sys.stderr, flush=True)


def read_csv(path, key):
    with open(path) as f:
        return {tuple(r[k] for k in key): r for r in csv.DictReader(f)}


def bruker_metadata(raw_date_dir, ts_rows):
    """Read the header of each T-series' PrairieView XML: start time (QC) and, from the first, imaging settings."""
    import re
    meta = {}
    for r in ts_rows:
        x = tseries_xml(raw_date_dir, r["tseries_name"])
        if not x:
            continue
        with open(x, "rb") as f:
            head = f.read(40000).decode("utf-8", "ignore")
        d = re.search(r'<PVScan[^>]*date="([^"]+)"', head)
        r["xml_start"] = d.group(1) if d else ""
        if not meta:
            def val(key, idx=None):
                if idx is None:
                    m = re.search(r'key="%s" value="([^"]+)"' % key, head)
                else:
                    m = re.search(r'key="%s">\s*<IndexedValue index="%s" value="([^"]+)"' % (key, idx), head)
                return m.group(1) if m else None
            meta = dict(laser_wavelength=val("laserWavelength", "0"), microns_per_pixel=val("micronsPerPixel", "XAxis"),
                        objective=val("objectiveLens"), objective_na=val("objectiveLensNA"),
                        zoom=val("opticalZoom"), frame_period=val("framePeriod"),
                        prairieview=(re.search(r'<PVScan version="([^"]+)"', head) or [None, None])[1])
    return meta


def tif_counts(raw_date_dir, names):
    """Imaging frames per T-series, counted from the raw PrairieView TIFFs (one file per frame per channel)."""
    out = []
    for nm in names:
        fs = os.listdir(os.path.join(raw_date_dir, nm))
        n = sum(1 for f in fs if f.endswith(".tif") and "_Ch2_" in f) or sum(1 for f in fs if f.endswith(".tif") and "_Ch1_" in f)
        out.append(n)
    return out


def frame_timestamps(P, wavesurfer=None, raw_date_dir=None, n_target=None, truncated_end=False):
    """Return (timestamps[s], tseries table rows, session_start_time).
    Older sessions can have more imaging frames than sync pulses in a T-series (the WaveSurfer recording
    stopped before imaging did). Then, given the raw TIFF folders, frame counts come from the TIFFs, the
    unsynced frames at the end of the T-series get times extrapolated at the frame period, and the
    concatenation is trimmed at the end to the number of frames in dff.mat."""
    ai = lm(os.path.join(P, "alignment_info.mat"), "alignment_info")
    ai = np.atleast_1d(ai)
    sync_n = [len(np.atleast_1d(a.frame_times)) for a in ai]
    lengths = list(sync_n)
    full_len = list(sync_n)
    if truncated_end and n_target is not None and sum(sync_n) > n_target:
        # the pipeline's dF/F stops before the end of the recording (frames dropped at the end of the
        # session); the NWB covers the dF/F frames only, and the tseries table records how many were left out
        rem = sum(sync_n) - n_target
        k = len(lengths) - 1
        while rem > 0:
            cut = min(rem, lengths[k] - 2)
            lengths[k] -= cut
            rem -= cut
            k -= 1
        log(f"dF/F ends {sum(sync_n) - n_target} frames before the end of the recording; "
            f"T-series trimmed: {[(i + 1, a_, b_) for i, (a_, b_) in enumerate(zip(sync_n, lengths)) if a_ != b_]}")
    elif n_target is not None and sum(sync_n) != n_target:
        assert raw_date_dir, f"sync frames {sum(sync_n)} != dF/F frames {n_target}; raw TIFF folders needed"
        lengths = tif_counts(raw_date_dir, [str(a.imaging_id) for a in ai])
        full_len = list(lengths)
        extra = sum(lengths) - n_target
        assert 0 <= extra < 50, (sum(lengths), n_target)
        lengths[-1] -= extra
        log(f"frame counts from TIFFs: {[(i + 1, s_, l_) for i, (s_, l_) in enumerate(zip(sync_n, lengths)) if s_ != l_]} "
            f"(T-series, sync, used); last {extra} TIFF frame(s) not in dff.mat")
    rows, ts = [], []
    starts = None
    if wavesurfer:
        import pyabf
        starts = []
        nseen = {}
        for a in ai:
            sweep = nseen.get(str(a.sync_id), 0)
            nseen[str(a.sync_id)] = sweep + 1
            fp = os.path.join(wavesurfer, str(a.sync_id))
            if not os.path.exists(fp):
                # some ABF files were renamed after processing (e.g. a typo fixed in the protocol name):
                # fall back to the one file with the same leading index and trailing sweep number
                parts = str(a.sync_id).split("_")
                hits = glob.glob(os.path.join(wavesurfer, parts[0] + "_*_" + parts[-1]))
                assert len(hits) == 1, f"sync file {a.sync_id} not found ({hits})"
                print(f"  sync file {a.sync_id} not found; using {os.path.basename(hits[0])}")
                fp = hits[0]
            abf = pyabf.ABF(fp, loadData=False)
            t_abf = abf.abfDateTime.replace(tzinfo=TZ)
            st_ = abf_sweep_starts(fp) if abf.nOperationMode != 3 else []   # 3 = gap-free (WaveSurfer files)
            if len(st_):
                # triggered Clampex file holding one or more T-series, one externally triggered sweep each (in order);
                # frame times are relative to the sweep, so add the sweep's start from the synch array
                assert sweep < len(st_), f"{a.sync_id}: T-series {sweep + 1} but {len(st_)} sweeps"
                t_abf = t_abf + dt.timedelta(seconds=float(st_[sweep]))
            starts.append(t_abf)
    src = "wavesurfer" if starts else "back_to_back"
    if starts is None and raw_date_dir:
        # no WaveSurfer files: take each T-series' start from its PrairieView XML header (1 s resolution)
        import re
        xs = []
        for a in ai:
            x = tseries_xml(raw_date_dir, str(a.imaging_id))
            m = None
            if x:
                with open(x, "rb") as f:
                    m = re.search(r'<PVScan[^>]*date="([^"]+)"', f.read(5000).decode("utf-8", "ignore"))
            if not m:
                xs = None
                break
            xs.append(dt.datetime.strptime(m.group(1), "%m/%d/%Y %I:%M:%S %p").replace(tzinfo=TZ))
        if xs:
            starts, src = xs, "prairieview_xml"
            log("T-series start times from PrairieView XML headers (no WaveSurfer files)")
    t0 = starts[0] if starts else None
    cursor = 0.0
    for i, a in enumerate(ai):
        ft = np.atleast_1d(a.frame_times).astype(float) / float(a.sync_sampling_rate)  # s in sync file
        L = lengths[i]
        n_extrap = max(0, L - len(ft))
        if n_extrap:
            per = np.median(np.diff(ft))
            ft = np.concatenate([ft, ft[-1] + per * np.arange(1, n_extrap + 1)])
        ft = ft[:L]
        if starts:
            t = (starts[i] - t0).total_seconds() + (ft - ft[0] if src == "prairieview_xml" else ft)
        else:
            t = cursor + (ft - ft[0])
        dtf = np.median(np.diff(ft))
        cursor = t[-1] + dtf
        ts.append(t)
        rows.append(dict(start_time=float(t[0]), stop_time=float(t[-1] + dtf), tseries_name=str(a.imaging_id),
                         sync_file=str(a.sync_id), n_frames=len(ft), start_is_provisional=starts is None, start_source=src,
                         n_frames_extrapolated=int(n_extrap), n_frames_not_in_dff=int(full_len[i] - L),
                         _sync_n=sync_n[i]))
    return np.concatenate(ts), rows, t0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--processed", required=True)
    ap.add_argument("--subject", required=True)
    ap.add_argument("--date", required=True)
    ap.add_argument("--metadata-dir", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--raw", default=None, help="RawData/<MOUSE> folder (has wavesurfer/<DATE>/ and <DATE>/TSeries-*/)")
    ap.add_argument("--no-raw-fluorescence", action="store_true")
    ap.add_argument("--sync-dir", default=None, help="folder with the session's sync ABF files, when it is not "
                                                       "<raw>/wavesurfer/<DATE> (e.g. Clampex/ClampX/<DATE>)")
    ap.add_argument("--passive-frame-offset", type=int, default=0,
                    help="add this to passive/imaging.mat frame ids (a stale file computed before other T-series were "
                         "added; check against passive_frames.mat first)")
    ap.add_argument("--suite2p", default=None, help="Suite2p plane folder, when it is not under --processed")
    ap.add_argument("--dff-truncated-end", action="store_true",
                    help="dff.mat is the first N frames of the recording (frames dropped at the end); check first")
    A = ap.parse_args()
    P = A.processed

    log("start")
    norm = lambda x: x.replace("-", "")
    subj = {norm(k[0]): v for k, v in read_csv(os.path.join(A.metadata_dir, "subjects.csv"), ["subject_id"]).items()}[norm(A.subject)]
    sess = {(norm(k[0]), k[1]): v for k, v in read_csv(os.path.join(A.metadata_dir, "sessions.csv"),
                                                        ["subject_id", "session_date"]).items()}[(norm(A.subject), A.date)]
    REVIEWER = not os.path.exists(os.path.join(P, "context_info.mat")) and os.path.isdir(os.path.join(P, "VR"))
    STIM_DIR = next((d_ for d_ in [os.path.join(P, "context_stim", "updated"), os.path.join(P, "spont_stim", "60")]
                     if os.path.isdir(d_)), None)

    # ---------------- timing ----------------
    ws = A.sync_dir or (os.path.join(A.raw, "wavesurfer", A.date) if A.raw else None)
    if ws and not os.path.isdir(ws):
        print("  no wavesurfer folder at", ws, "-> T-series starts from PrairieView XML if available, else back to back"); ws = None
    n_dff = mat_shape(os.path.join(P, "dff.mat"))[1]
    t, ts_rows, t0 = frame_timestamps(P, ws, os.path.join(A.raw, A.date) if A.raw else None, n_dff,
                                      truncated_end=A.dff_truncated_end)
    n_dropped_end = sum(r["n_frames_not_in_dff"] for r in ts_rows)
    xml_meta = bruker_metadata(os.path.join(A.raw, A.date), ts_rows) if A.raw else {}
    n_frames = len(t)
    log(f"timing done: {n_frames} frames, {len(ts_rows)} T-series")
    if t0 is None:
        t0 = dt.datetime.fromisoformat(A.date).replace(tzinfo=TZ)
    fr = 1.0 / np.median(np.diff(t[: ts_rows[0]["n_frames"]]))

    def ft(i0):  # 1-based concatenated frame index -> time
        return float(t[int(i0) - 1])

    # ---------------- file + subject ----------------
    vir = (subj["virus"] or "").lower()
    opto_virus = ("syn-ChrimsonR" if "chrimson" in vir else
                  "CAG-tdTomato (opsin-free control)" if "cag-tdtom" in vir else "not recorded")
    is_opsin = opto_virus == "syn-ChrimsonR"
    irr = ("a 1000 ms FM sweep" if "fm_sweep" in sess["cohorts"] else
           "a 100 ms sinusoidally amplitude-modulated (sAM) sound" if "sam_100ms" in sess["cohorts"] else "an irrelevant sound")
    has_corr = REVIEWER and os.path.isdir(os.path.join(P, "passive_corridor"))
    rev_desc = (
        f"Two-photon calcium imaging of PPC in a {subj['genotype']} mouse in the irrelevant-sound experiments of the "
        f"revision: active context (virtual-reality auditory localization task), passive sound presentation"
        + (" and a passive corridor context (the virtual corridor without the task)" if has_corr else "")
        + f". On some trials {irr} (task-irrelevant) was played together with the task-relevant localization sound; "
        f"in the passive context it was also played alone. No LED photostimulation in this session. "
        f"Processed data only (Suite2p ROIs, dF/F, OASIS deconvolution, behaviour). Protocol notes: {sess['protocol']}")
    nwb = NWBFile(
        session_description=rev_desc if REVIEWER else (
            (f"Two-photon calcium imaging of PPC in a {subj['genotype']} mouse across task-engaged (active, virtual-reality "
             f"auditory localization), passive sound presentation and spontaneous contexts. "
             if os.path.exists(os.path.join(A.processed, "context_info.mat")) else
             f"Two-photon calcium imaging of PPC in a {subj['genotype']} mouse in the spontaneous context only "
             f"(running on the ball, no task or sounds), with LED photostimulation and zero-power control T-series. ")
            + f"Auditory cortex was "
            f"injected with {opto_virus}; amber-LED (595 nm) light through the objective "
            + ("photostimulated ChrimsonR-expressing auditory-cortex axons in PPC. " if is_opsin else
               "was delivered as in opsin-expressing mice (opsin-free control). ")
            + f"Processed data only (Suite2p ROIs, dF/F, OASIS deconvolution, behaviour). "
            f"Protocol notes: {sess['protocol']}"),
        identifier=str(uuid.uuid4()),
        session_start_time=t0,
        session_id=A.date.replace("-", ""),   # DANDI names files sub-<subject>_ses-<session_id>
        experimenter=["Bassi, Constanza"],
        lab="Runyan Lab",
        institution="University of Pittsburgh",
        experiment_description="Bassi et al., Nature Communications (in revision). Cohort(s): " + sess["cohorts"],
        keywords=["posterior parietal cortex", "two-photon imaging"] + (["optogenetics"] if STIM_DIR else [])
                 + ["auditory", "SOM", "PV" if "PV" in (subj["genotype"] or "").upper() else "VIP",
                    "virtual reality", "behavioral context"] + (["irrelevant sound"] if REVIEWER else []),
        notes=((("T-series start times come from the PrairieView XML headers (1 s resolution) because the WaveSurfer "
               "sync files for this session were not available; times within each T-series are exact (sync pulses)."
               if ts_rows[0]["start_source"] == "prairieview_xml" else
               None if not ts_rows[0]["start_is_provisional"] else
               "T-series start times are provisional: T-series were placed back to back because the WaveSurfer "
               "files with recording start times were not available at conversion. Times within each T-series "
               "are exact. Session start time is the session date at 00:00 local time.") or "")
              + ((f" The analysis pipeline's dF/F ends {n_dropped_end} frames before the end of the recording "
                  "(end of the session dropped; see tseries.n_frames_not_in_dff); this file covers the dF/F frames only."
                  ) if n_dropped_end >= 50 else "")
              + (f" Passive trial frame ids in passive/imaging.mat were shifted by {A.passive_frame_offset} frames: that "
                 f"file was made before other T-series were added to the session (its trials started "
                 f"{A.passive_frame_offset} frames before their sounds in passive/passive_frames.mat, which the analysis "
                 f"uses); trial windows are therefore approximate to about +-15 frames." if A.passive_frame_offset else "")
              ).strip() or None,
    )
    nwb.subject = Subject(subject_id=A.subject, species="Mus musculus", sex=subj["sex"] or "U",
                          genotype=subj["genotype"] or None,
                          date_of_birth=(dt.datetime.fromisoformat(subj["date_of_birth"]).replace(tzinfo=TZ)
                                         if subj["date_of_birth"] else None),
                          description=((f"Surgery {subj['surgery_date']}: {subj['surgery']}. PPC: GCaMP6f with "
                                        f"Flp-dependent mCherry (SOM) and Cre-dependent tdTomato (PV). Auditory "
                                        f"cortex: GCaMP6f with {opto_virus}. Surgery log entry: {subj['virus']}")
                                       if "gcamp" in vir else "Surgery and virus details not yet recorded."))

    # ---------------- ophys ----------------
    if A.suite2p:
        S2P = A.suite2p
    elif os.path.isdir(os.path.join(P, "suite2p", "plane0")):
        S2P = os.path.join(P, "suite2p", "plane0")
    else:
        S2P = os.path.join(P, "suite2p")
    ops = np.load(os.path.join(S2P, "ops.npy"), allow_pickle=True).item()
    scope = nwb.create_device(name="Microscope", description=f"Bruker {sess['rig']} two-photon microscope",
                              manufacturer="Bruker")
    green = OpticalChannel(name="Green", description="GCaMP6f", emission_lambda=510.0)
    red = OpticalChannel(name="Red", description="mCherry / tdTomato (cell-type labels)", emission_lambda=610.0)
    plane = nwb.create_imaging_plane(
        name="ImagingPlane", optical_channel=[green, red], imaging_rate=float(fr),
        description=(f"Single plane, {sess['depth_um']} um below the surface. "
                     + (f"{xml_meta.get('objective')} (NA {xml_meta.get('objective_na')}), zoom {xml_meta.get('zoom')}, "
                        f"512 x 512 px, resonant galvo, PrairieView {xml_meta.get('prairieview')}" if xml_meta else
                        "Imaging settings not read (raw PrairieView XML not available at conversion).")),
        device=scope, indicator="GCaMP6f",
        excitation_lambda=float(xml_meta["laser_wavelength"]) if xml_meta.get("laser_wavelength") else np.nan,
        grid_spacing=([float(xml_meta["microns_per_pixel"])] * 2 if xml_meta.get("microns_per_pixel") else None),
        grid_spacing_unit="micrometers",
        location="Posterior parietal association areas")

    stat = np.load(os.path.join(S2P, "stat.npy"), allow_pickle=True)
    iscell = np.load(os.path.join(S2P, "iscell.npy"))
    kept = np.where(iscell[:, 0] > 0)[0]
    dff = lm(os.path.join(P, "dff.mat"), "dff")
    excluded_note = ""
    nonfinite_rows = np.where(~np.isfinite(dff).any(1))[0]
    use_exact = (dff.shape[0] != len(kept) and os.path.exists(os.path.join(P, "dff_no_excluded.mat"))
                 and mat_shape(os.path.join(P, "dff_no_excluded.mat"))[0] == len(kept))
    direct_ok = False
    if dff.shape[0] == len(kept) and len(nonfinite_rows):
        # same number of rows as iscell ROIs, but some dF/F rows are non-finite: check the direct mapping
        # (row i = i-th iscell ROI) on the finite rows before falling back to matching
        Fm = np.load(os.path.join(S2P, "F.npy"), mmap_mode="r")
        Nm = np.load(os.path.join(S2P, "Fneu.npy"), mmap_mode="r")
        W = slice(0, min(40000, dff.shape[1]))
        X = (Fm[kept][:, W] - 0.7 * Nm[kept][:, W]).astype(float)
        Y = np.nan_to_num(dff[:, W].astype(float), posinf=0, neginf=0)
        zs_ = lambda a: (a - a.mean(1, keepdims=True)) / np.where(a.std(1, keepdims=True) > 0, a.std(1, keepdims=True), 1)
        C = zs_(Y) @ zs_(X).T / X.shape[1]
        okr = [i for i in range(len(kept)) if i not in set(nonfinite_rows)]
        direct_ok = all(C[i].argmax() == i for i in okr) and np.median(np.diag(C)[okr]) > 0.9
        print(f"  direct row->iscell mapping: {'verified' if direct_ok else 'FAILED'} (median r "
              f"{np.median(np.diag(C)[okr]):.3f}, min {np.diag(C)[okr].min():.3f})")
        del X, Y, C
        if direct_ok:
            excluded_note = (f" dF/F of {len(nonfinite_rows)} cell(s) (rows {nonfinite_rows.tolist()}) is non-finite in the "
                             f"pipeline output and is kept as is.")
    if (dff.shape[0] != len(kept) or len(nonfinite_rows)) and not direct_ok:
        if use_exact:
            # some sessions dropped a few cells after Suite2p; dff_no_excluded.mat keeps all iscell ROIs
            full = lm(os.path.join(P, "dff_no_excluded.mat"), "dff")
            probe = np.nan_to_num(full[:, :2000])
            match = []
            for r in np.nan_to_num(dff[:, :2000]):
                hit = np.where(np.all(np.isclose(probe, r), axis=1))[0]
                assert len(hit) == 1, "could not match a dff row to dff_no_excluded"
                match.append(int(kept[hit[0]]))
            how = "dff.mat vs dff_no_excluded.mat"
            del full, probe
        else:
            # match each dff row to the Suite2p ROI (any ROI, not only iscell) whose neuropil-subtracted F
            # (F - 0.7 Fneu) correlates best over the first 40,000 frames. Must be one-to-one and in Suite2p
            # order. A row with no finite values (a broken dF/F in the pipeline) takes the one iscell ROI left
            # between its matched neighbours.
            W = slice(0, min(40000, dff.shape[1]))
            Fm = np.load(os.path.join(S2P, "F.npy"), mmap_mode="r")
            Nm = np.load(os.path.join(S2P, "Fneu.npy"), mmap_mode="r")
            X = np.nan_to_num((Fm[:, W] - 0.7 * Nm[:, W]).astype(float))
            Y = np.nan_to_num(dff[:, W].astype(float), posinf=0, neginf=0)
            def zs(a):
                a = a - a.mean(1, keepdims=True)
                sd = a.std(1, keepdims=True)
                return np.where(sd > 0, a / np.where(sd > 0, sd, 1), 0)
            C = zs(Y) @ zs(X).T / X.shape[1]
            match = [int(i) for i in C.argmax(1)]
            ok = [i for i in range(len(match)) if i not in set(nonfinite_rows)]
            mo = [match[i] for i in ok]
            assert len(set(mo)) == len(mo), "trace matching not one-to-one"
            assert mo == sorted(mo), "matched ROIs out of Suite2p order"
            sC = np.sort(C[ok], 1)
            print(f"  ROI matching by trace correlation: best r min {sC[:, -1].min():.3f}, median "
                  f"{np.median(sC[:, -1]):.3f}; best-minus-second r min {(sC[:, -1] - sC[:, -2]).min():.3f}")
            for i in nonfinite_rows:
                lo = max([match[j] for j in ok if j < i], default=-1)
                hi = min([match[j] for j in ok if j > i], default=10 ** 9)
                gap = [int(k_) for k_ in kept if lo < k_ < hi]
                assert len(gap) == 1, f"cannot place non-finite dff row {i} (candidates {gap})"
                match[i] = gap[0]
            how = "dff.mat rows matched to Suite2p ROIs by trace correlation"
            del X, Y, C
        assert match == sorted(match) and len(set(match)) == len(match)
        dropped = [int(k_) for k_ in kept if k_ not in set(match)]
        added = [int(m_) for m_ in match if m_ not in set(kept.tolist())]
        excluded_note = ((f" {len(dropped)} Suite2p iscell ROIs ({dropped}) were excluded by the analysis pipeline "
                          f"({how}) and are not included." if dropped else "")
                         + (f" {len(added)} analysed cell(s) (ROI {added}) are not marked iscell in the Suite2p output "
                            f"available at conversion (the pipeline used an earlier cell selection)." if added else "")
                         + (f" dF/F of {len(nonfinite_rows)} cell(s) (rows {nonfinite_rows.tolist()}) is non-finite in the "
                            f"pipeline output and is kept as is." if len(nonfinite_rows) else ""))
        print("  excluded cells (suite2p idx):", dropped, "| added (not iscell):", added,
              "| non-finite dff rows:", nonfinite_rows.tolist())
        kept = np.array(match)
    n = len(kept)
    log(f"{n} cells")
    ctype = np.array([""] * n, dtype=object)
    has_labels = os.path.isdir(os.path.join(P, "red_variables"))
    if has_labels:
        for f, lab in [("pyr_cells", "Pyr"), ("mcherry_cells", "SOM"), ("tdtom_cells", "PV")]:
            idx = np.atleast_1d(lm(os.path.join(P, "red_variables", f + ".mat"), f)).astype(int) - 1
            ctype[idx] = lab
        if REVIEWER and (ctype == "").any():
            miss = np.where(ctype == "")[0]
            assert len(miss) <= 2, f"{len(miss)} cells without a cell-type label"
            ctype[miss] = "unassigned"
            excluded_note += (f" {len(miss)} cell(s) (rows {miss.tolist()}) are in none of the red_variables lists and are "
                              f"'unassigned' (counted among all neurons, but in no cell type, in the paper).")
            print("  cells without a cell-type label (rows):", miss.tolist())
        assert (ctype != "").all(), "some kept cells have no cell-type label"
    else:
        ctype[:] = "unlabeled"
        excluded_note += (" No red-channel cell-type labels were made for this session; all cells are 'unlabeled' "
                          "(the paper analyses these sessions as all cells pooled).")

    ophys = nwb.create_processing_module("ophys", "Processed two-photon data (Suite2p + Runyan Lab pipeline)")
    seg = ImageSegmentation()
    ophys.add(seg)
    ps = seg.create_plane_segmentation(
        name="PlaneSegmentation", imaging_plane=plane,
        description=("Suite2p ROIs kept as cells (iscell). Cell type from red-channel labels in PV-Cre;SOM-Flp mice: "
                     "SOM = mCherry+ (Flp-dependent), PV = tdTomato+ (Cre-dependent), Pyr = unlabelled "
                     "(red_variables/*.mat)." if has_labels else "Suite2p ROIs kept as cells (iscell).") + excluded_note)
    ps.add_column("suite2p_roi_index", "0-based index of the ROI in the Suite2p output (stat.npy)")
    ps.add_column("cell_type", "Pyr (unlabelled), SOM (Flp-dependent mCherry+), PV (Cre-dependent tdTomato+), "
                               "or 'unlabeled' where no red-channel labelling was done for the session"
                               + ("; 'unassigned' = in none of the red_variables lists" if (ctype == "unassigned").any() else ""))
    ps.add_column("iscell_probability", "Suite2p classifier probability")
    for k, i in enumerate(kept):
        s = stat[i]
        ps.add_roi(pixel_mask=list(zip(s["xpix"].astype(int), s["ypix"].astype(int), s["lam"].astype(float))),
                   suite2p_roi_index=int(i), cell_type=ctype[k], iscell_probability=float(iscell[i, 1]))
    rois = ps.create_roi_table_region("all kept cells", region=list(range(n)))

    global TMP
    TMP = os.path.join(os.path.expanduser("~"), "nwb_tmp", A.subject + "_" + A.date)   # scratch outside the output folder
    os.makedirs(TMP, exist_ok=True)
    chunks = (min(n_frames, 3000), min(n, 64))
    assert dff.shape == (n, n_frames), dff.shape
    dff_data = big(dff, "dff", chunks)
    del dff
    ts_ref = RoiResponseSeries(name="DfOverF", data=dff_data, rois=rois, unit="n.a.",
                               timestamps=gz(t), description=(
                                   "dF/F as used in the paper (dff.mat; Runyan Lab pydff pipeline on Suite2p "
                                   "fluorescence)." + (" Photostimulation artifact frames are listed in "
                                   "intervals/photostim_events." if STIM_DIR else "")))
    ophys.add(DfOverF(roi_response_series=[ts_ref]))
    dec = lm(os.path.join(P, "deconv", "deconv.mat"), "deconv")
    assert dec.shape == (n, n_frames)
    dec_data = big(dec, "deconv", chunks)
    ophys.add(TimeSeries(name="Deconvolved", data=dec_data, unit="n.a.", timestamps=ts_ref,
                         description="OASIS deconvolved activity (MATLAB OASIS, run_deconv_acrossmice.m); "
                                     "rows of PlaneSegmentation in order."))
    del dec
    if not A.no_raw_fluorescence:
        fl = Fluorescence(name="Fluorescence")
        for name, f in [("RoiResponseSeries", "F.npy"), ("Neuropil", "Fneu.npy")]:
            a = np.load(os.path.join(S2P, f), mmap_mode="r")
            d = big((a[kept] if a.shape[0] != n else a)[:, :n_frames], f[:-4], chunks)   # Suite2p may hold extra tail frames
            del a
            fl.add_roi_response_series(RoiResponseSeries(name=name, data=d, rois=rois, unit="a.u.",
                                                         timestamps=ts_ref, description=f"Suite2p {f}, kept cells"))
        ophys.add(fl)
    imgs = [GrayscaleImage(name=k, data=np.asarray(ops[k], dtype=np.float32), description=f"Suite2p ops['{k}']")
            for k in ["meanImg", "meanImg_chan2", "max_proj", "Vcorr", "meanImgE"] if k in ops]
    ophys.add(Images(name="SummaryImages", images=imgs, description="Suite2p summary images"))

    log("ophys objects built")
    # ---------------- T-series and contexts ----------------
    file_ctx = {}
    if os.path.exists(os.path.join(P, "context_info.mat")):
        ci = lm(os.path.join(P, "context_info.mat"), "context_info")
        for c, files in enumerate(np.atleast_1d(ci.files)):
            for f in np.atleast_1d(files):
                file_ctx[int(f)] = CONTEXTS[c]
    elif REVIEWER:   # irrelevant-sound sessions: context from the sync file name
        file_ctx = {i + 1: reviewer_context(r["sync_file"]) for i, r in enumerate(ts_rows)}
        assert "unknown" not in file_ctx.values(), file_ctx
    else:   # spontaneous-only session (opto-control mice): no task or passive sounds
        file_ctx = {i + 1: "spontaneous" for i in range(len(ts_rows))}
    import re as _re
    for r in ts_rows:   # ambient amber LED level, when the T-series name records it (e.g. TSeries-11_stim_4amber)
        m_ = _re.search(r"_(\d+)amber", r["tseries_name"], _re.I)
        r["ambient_led_setting"] = int(m_.group(1)) if m_ else -1
    tsr = TimeIntervals(name="tseries", description="Bruker T-series (imaging files) concatenated in this session")
    for c, d in [("tseries_name", "PrairieView T-series name"), ("sync_file", "WaveSurfer file for this T-series"),
                 ("n_frames", "imaging frames"), ("start_is_provisional", "True if T-series were placed back to back because no start time was recorded"),
                 ("start_source", "where the T-series start time comes from: wavesurfer (sync file header), "
                                  "prairieview_xml (imaging XML header, 1 s resolution) or back_to_back"),
                 ("context", "active, passive, spontaneous or passive_corridor"), ("xml_start", "PrairieView XML start time (QC; 1 s resolution)"),
                 ("ambient_led_setting", "ambient amber LED setting from the T-series name (0-6); -1 if not recorded"),
                 ("n_frames_extrapolated", "frames at the end of the T-series with no sync pulse; their times are "
                                           "extrapolated at the frame period"),
                 ("n_frames_not_in_dff", "frames recorded at the end of the T-series that are not in the pipeline's "
                                         "dF/F (and so not in this file)")]:
        tsr.add_column(c, d)
    for i, r in enumerate(ts_rows):
        r.setdefault("xml_start", "")
        tsr.add_row(**{k_: v_ for k_, v_ in r.items() if not k_.startswith("_")}, context=file_ctx.get(i + 1, "unknown"))
    nwb.add_time_intervals(tsr)
    off = np.concatenate([[0], np.cumsum([r["n_frames"] for r in ts_rows])])

    # ---------------- behaviour: running + VR ----------------
    beh = nwb.create_processing_module("behavior", "Running and virtual-reality behaviour")
    bts = BehavioralTimeSeries(name="Running")
    for fname, var, name, desc, T in [
            ("velocity_vector.mat", "velocity_vector", "speed", "Ball running speed per imaging frame (velocity_vector)", False),
            ("velocity_smooth.mat", "velocity_smooth", "speed_smoothed", "Smoothed running speed (velocity_smooth)", False),
            ("corrected_velocity.mat", "corrected_velocity", "ball_velocity_components",
             "Calibrated ball velocity, 3 sensor components (corrected_velocity)", True)]:
        if not os.path.exists(os.path.join(P, fname)):
            continue
        v = np.asarray(lm(os.path.join(P, fname), var), dtype=np.float32)
        v = v.T if T else v
        sync_total = sum(r["_sync_n"] for r in ts_rows)
        if v.shape[0] != n_frames and v.shape[0] == sync_total:
            # running was computed per synced frame; place it in each T-series' frames, NaN where frames had no sync
            full = np.full((n_frames,) + v.shape[1:], np.nan, np.float32)
            src = 0
            for i_, r in enumerate(ts_rows):
                k_ = min(r["_sync_n"], r["n_frames"])
                full[off[i_]:off[i_] + k_] = v[src:src + k_]
                src += r["_sync_n"]
            v = full
            desc += " NaN for frames without a sync pulse."
        if v.shape[0] != n_frames:
            print(f"  {fname}: {v.shape[0]} samples vs {n_frames} frames, skipped"); continue
        bts.add_timeseries(TimeSeries(name=name, data=gz(v), unit="cm/s", timestamps=ts_ref, description=desc))
    beh.add(bts)

    vr_keys = ["y_position", "x_position", "view_angle", "x_velocity", "y_velocity", "is_reward", "in_ITI"]
    vr = {k: np.full(n_frames, np.nan, np.float32) for k in vr_keys}
    trials = []
    ctx_files = {c: [i for i in sorted(file_ctx) if file_ctx[i] == c] for c in set(file_ctx.values())}
    trial_srcs = [("active", "VR", "imaging.mat"), ("passive", "passive", "imaging.mat")]
    corr_spin, corr_analysed = set(), False
    if has_corr:
        # [fix 2026-12-18] Spinning trials come from the fixed corridor analysis: corridor_spinning_trials.csv in
        # --metadata-dir (written by helpers/reviewer/fix_corridor_spinning.py from
        # corridor_spinning_and_restored_trials.mat). The saved passive_corridor/imaging.mat and imaging_og.mat had
        # good_trial blanked repeatedly by a pipeline bug (wrong trials), so they are not used for this, and
        # good_trial of corridor trials with frames is restored, as the fixed analysis does.
        sp_ = os.path.join(A.metadata_dir, "corridor_spinning_trials.csv")
        if os.path.exists(sp_):
            with open(sp_) as f_:
                for r_ in csv.DictReader(f_):
                    if norm(r_["subject_id"]) == norm(A.subject) and r_["session_date"] == A.date:
                        corr_analysed = True
                        if r_["spinning_trial_index_in_context"]:
                            corr_spin.add(int(r_["spinning_trial_index_in_context"]))
        print(f"  passive_corridor: {'in' if corr_analysed else 'NOT in'} the corridor analysis; "
              f"{len(corr_spin)} spinning trial(s)")
        og_f = "imaging_og.mat" if os.path.exists(os.path.join(P, "passive_corridor", "imaging_og.mat")) else "imaging.mat"
        trial_srcs.append(("passive_corridor", "passive_corridor", og_f))
    for ctx, folder, fname in trial_srcs:
        if not os.path.exists(os.path.join(P, folder, fname)):
            continue
        im = np.atleast_1d(lm(os.path.join(P, folder, fname), "imaging"))
        poff = A.passive_frame_offset if ctx == "passive" else 0
        glob_ids = ctx == "passive"
        if REVIEWER and ctx != "passive":
            # frame ids are per T-series (ViRMEn-aligned trials) unless the block was processed like passive sounds
            # (session-wide ids; e.g. a corridor block without ViRMEn files)
            v_ = [t_ for t_ in im if np.size(t_.frame_id) and np.size(t_.file_num) == 1]
            mx_ = max(int(np.max(t_.frame_id)) for t_ in v_) if v_ else 0
            glob_ids = mx_ > max(r_["n_frames"] for r_ in ts_rows)
            if glob_ids:
                print(f"  {ctx}: trial frame ids are session-wide (block processed like passive sounds; no ViRMEn movement)")
        for k, tr in enumerate(im):
            if np.size(tr.frame_id) == 0:
                continue
            if np.size(tr.file_num) != 1:
                # no T-series recorded for this trial; the pipeline cannot place it (fix_vr_sound_frames gives it no sounds)
                print(f"  {ctx} trial {k + 1}: frames but no file_num; skipped")
                continue
            fid = np.atleast_1d(tr.frame_id).astype(int)
            if REVIEWER and not glob_ids:
                # file_num counts the T-series of this context only; frame ids are within that T-series
                cf_ = ctx_files[ctx]
                assert int(tr.file_num) <= len(cf_), (ctx, k, int(tr.file_num), cf_)
                base = off[cf_[int(tr.file_num) - 1] - 1]
            elif REVIEWER:
                base = poff
            else:
                base = off[int(tr.file_num) - 1] if ctx == "active" else 0   # passive frame ids are already global
            g = np.arange(fid.min(), fid.max() + 1) + base            # 1-based global frames
            if REVIEWER:
                fs_ = np.searchsorted(off, [g[0], g[-1]], side="left")   # 1-based T-series of first/last frame
                if glob_ids and file_ctx[int(fs_[0])] == ctx and file_ctx.get(int(fs_[1])) != ctx:
                    # session-wide ids processed like passive trials: the last trial can run past its block
                    end_ = off[int(fs_[0])]
                    j_ = int(fs_[0]) + 1
                    while file_ctx.get(j_) == ctx:
                        end_ = off[j_]; j_ += 1
                    assert g[-1] - end_ <= 200, (ctx, k + 1, g[-1], end_)
                    print(f"  {ctx} trial {k + 1}: ends {g[-1] - end_} frames into the next block; clipped at frame {end_}")
                    g = g[g <= end_]
                    fs_ = np.searchsorted(off, [g[0], g[-1]], side="left")
                # a trial may straddle two T-series of the same context (passive trials around a T-series boundary)
                assert all(file_ctx[int(x_)] == ctx for x_ in range(fs_[0], fs_[1] + 1)), (ctx, k + 1, g[0], g[-1], fs_)
            mv = tr.movement_in_imaging_time
            if ctx in ("active", "passive_corridor") and not glob_ids:
                for key in vr_keys:
                    vr[key][g - 1] = np.asarray(getattr(mv, key), dtype=np.float32)
            ev = tr.frame_id_events
            def first(name):
                x = np.atleast_1d(getattr(ev, name, [])).astype(float) if hasattr(ev, name) else np.array([])
                x = x[np.isfinite(x)]
                return ft(int(np.min(x)) + base) if len(x) else np.nan
            info = tr.virmen_trial_info
            extra_ = (dict(excluded_as_spinning=bool(ctx == "passive_corridor" and (k + 1) in corr_spin))
                      if REVIEWER else dict(is_stim_trial=bool(info.is_stim_trial)))
            trials.append(dict(start_time=ft(g[0]), stop_time=ft(g[-1]) + 1 / fr, context=ctx,
                               trial_index_in_context=k + 1,
                               tseries=int(np.searchsorted(off, g[0], side="left")) if REVIEWER else int(tr.file_num),
                               first_frame=int(g[0]), last_frame=int(g[-1]),
                               condition=int(info.condition), **extra_,
                               correct=int(info.correct) if ctx == "active" else -1,
                               left_turn=int(info.left_turn) if ctx == "active" else -1,
                               good_trial=bool(np.size(tr.good_trial) and int(tr.good_trial) == 1)
                                          or (ctx == "passive_corridor" and corr_analysed and np.size(tr.good_trial) == 0),
                               iti_start_time=first("iti"), reward_start_time=first("reward")))
    has_vr = bool(np.isfinite(vr["y_position"]).any())
    pos = Position(name="Position")
    pos.add_spatial_series(SpatialSeries(name="vr_position", data=gz(np.stack([vr["x_position"], vr["y_position"]], 1)),
                                         reference_frame="ViRMEn maze coordinates (virtual units); y along the stem", unit="n.a.",
                                         timestamps=ts_ref,
                                         description="Virtual position per imaging frame during active-context trials" +
                                                     (" and passive-corridor trials" if has_corr else "") + " (NaN elsewhere)"))
    if has_vr:
      beh.add(pos)
      beh.add(CompassDirection(name="ViewAngle", spatial_series=SpatialSeries(
        name="view_angle", data=gz(vr["view_angle"]), reference_frame="ViRMEn heading", unit="radians",
        timestamps=ts_ref, description="Virtual heading per imaging frame during active" +
        (" and passive-corridor" if has_corr else "") + " trials (NaN elsewhere)")))
      vrts = BehavioralTimeSeries(name="VirtualReality")
      for key in ["x_velocity", "y_velocity", "is_reward", "in_ITI"]:
          vrts.add_timeseries(TimeSeries(name=key, data=gz(vr[key]), unit="VR units/s" if "velocity" in key else "n.a.",
                                         timestamps=ts_ref, description=f"ViRMEn {key} per imaging frame (NaN outside active" +
                                                     (" and passive-corridor" if has_corr else "") + " trials)"))
      beh.add(vrts)

    log("behaviour built")
    # ---------------- trials ----------------
    trials.sort(key=lambda r: r["start_time"])
    descs = dict(context="active (VR task) or passive (sounds without task)" +
                         (", or passive_corridor (virtual corridor without the task)" if has_corr else ""),
                 trial_index_in_context="1-based index into VR/imaging.mat or passive/imaging.mat" +
                                        (" (passive_corridor: passive_corridor/imaging_og.mat)" if has_corr else ""),
                 tseries="1-based T-series number (see intervals/tseries)",
                 first_frame="first imaging frame of the trial (1-based, concatenated)",
                 last_frame="last imaging frame of the trial (1-based, concatenated)",
                 condition="sound condition (speaker location; 1 and 2 = left/right)",
                 is_stim_trial="LED photostimulation trial",
                 excluded_as_spinning=(
                     "passive_corridor trial classified as spinning by the fixed spinning detection of the paper's "
                     "corridor analysis (pool_activity_sounds_vr_and_passive_corridor.m, fixed 2026-12-16: detect_spinning_trials "
                     "on trials with sounds, imaging-index numbering); such trials are left out of the corridor analysis. "
                     "False elsewhere, and False for every trial of a corridor session not in that analysis. "
                     "(Corrected 2026-12-18: earlier versions of this file took it from a passive_corridor/imaging.mat whose "
                     "good_trial had been blanked repeatedly by a pipeline bug.)"),
                 correct="1 correct, 0 incorrect (active only; -1 for passive)",
                 left_turn="1 left choice, 0 right (active only; -1 for passive)",
                 good_trial="trial passed the pipeline's quality check (good_trial)" + (
                     ". passive_corridor trials: True for every trial with imaging frames (good_trial blanked by an earlier "
                     "pipeline bug restored, as the fixed analysis does; corrected 2026-12-18)" if has_corr else ""),
                 iti_start_time="start of inter-trial interval", reward_start_time="first reward frame (NaN if none)")
    if REVIEWER:
        descs.pop("is_stim_trial")
        descs["condition"] = ("1 / 2: task-relevant sound alone from the left / right speaker; 3 / 4: left / right "
                              "task-relevant sound with the irrelevant sound added; 5 (passive only): irrelevant sound alone")
    else:
        descs.pop("excluded_as_spinning")
    if trials:
        for c, d in descs.items():
            nwb.add_trial_column(c, d)
        for r in trials:
            nwb.add_trial(**r)

    # ---------------- sound presentations ----------------
    snd = TimeIntervals(name="sound_presentations", description="Every sound repeat played (vr_sound_frames / passive_frames)")
    for c, d in ([("sound_type", "relevant (task sound alone), relevant+irrelevant, or irrelevant (alone)"),
                  ("trial_index_in_context", "trial_index_in_context of the sound's trial (passive: from trial_num; "
                                             "active / passive_corridor: the trial whose frames contain the sound; -1: none)")]
                 if REVIEWER else []) + [("context", "active or passive" + (" or passive_corridor" if has_corr else "")),
                 ("condition", "sound condition (speaker)" if not REVIEWER else descs["condition"]),
                 ("trial_num", "trial number within context (pipeline numbering)"),
                 ("og_trial_num", "trial number within the T-series"),
                 ("first_frame", "1-based concatenated frame"), ("last_frame", "1-based concatenated frame")]:
        snd.add_column(c, d)
    snd_srcs = [("active", "VR/vr_sound_frames.mat", "vr_sound_frames"),
                ("passive", "passive/passive_frames.mat", "passive_frames")]
    if has_corr:
        snd_srcs.append(("passive_corridor", "passive_corridor/passive_corridor_sound_frames.mat", "passive_corridor_sound_frames"))
    for ctx, f, var in snd_srcs:
        if not os.path.exists(os.path.join(P, f)):
            continue
        s = lm(os.path.join(P, f), var)
        cf = np.atleast_2d(np.asarray(s.corr_frames, dtype=float))
        # rows with a 0 frame or end < start are sounds cut by a T-series boundary (no imaging frames)
        bad_rows = np.isnan(cf).any(1) | (np.nan_to_num(cf) < 1).any(1) | (cf[:, 1] < cf[:, 0])
        if bad_rows.any():
            print(f"  {ctx}: {int(bad_rows.sum())} sound presentations without imaging frames skipped")
        rows = []
        for i in range(cf.shape[0]):
            if bad_rows[i]:
                continue
            rows.append(i)
        rows.sort(key=lambda i: cf[i, 0])
        tr_ctx = [r_ for r_ in trials if r_["context"] == ctx]
        for i in rows:
            ex_ = {}
            if REVIEWER:
                cnd = int(np.atleast_1d(s.condition)[i])
                if ctx == "passive":   # passive trial_num indexes passive/imaging.mat
                    tn_ = int(np.atleast_1d(s.trial_num)[i])
                    hit = [tn_] if any(r_["trial_index_in_context"] == tn_ for r_ in tr_ctx) else []
                else:
                    hit = [r_["trial_index_in_context"] for r_ in tr_ctx
                           if r_["first_frame"] <= cf[i, 0] and cf[i, 1] <= r_["last_frame"]]
                ex_ = dict(sound_type={1: "relevant", 2: "relevant", 3: "relevant+irrelevant", 4: "relevant+irrelevant",
                                       5: "irrelevant"}.get(cnd, "unknown"),
                           trial_index_in_context=int(hit[0]) if len(hit) == 1 else -1)
            snd.add_row(**ex_, start_time=ft(cf[i, 0]), stop_time=ft(cf[i, 1]) + 1 / fr, context=ctx,
                        condition=int(np.atleast_1d(s.condition)[i]), trial_num=int(np.atleast_1d(s.trial_num)[i]),
                        og_trial_num=int(np.atleast_1d(s.og_trial_num)[i]), first_frame=int(cf[i, 0]),
                        last_frame=int(cf[i, 1]))
    if len(snd):
        nwb.add_time_intervals(snd)

    # ---------------- optogenetics ----------------
    bf = np.zeros((0, 2), int)
    if STIM_DIR:
      led = nwb.create_device(name="AmberLED", description=(
          "595 nm amber LED through the objective, controlled by PrairieView MarkPoints (100 ms pulses; externally "
          "triggered in active and passive contexts). Average power 7.8 mW at the usual PrairieView setting (~325 on "
          "PrairieView's 0-1000 power-gain scale)."))
      site = OptogeneticStimulusSite(name="PPC_LED", device=led, excitation_lambda=595.0,
                                     location="PPC imaging field (axons from auditory cortex)",
                                     description=f"Auditory cortex injected with {opto_virus}")
      nwb.add_ogen_site(site)
      SD = STIM_DIR
      bf = np.atleast_2d(lm(os.path.join(SD, "bad_frames.mat"), "bad_frames")).astype(int)
      exp_ = set(np.atleast_1d(lm(os.path.join(SD, "exp.mat"), "exp")).astype(int))
      nonexp = set(np.atleast_1d(lm(os.path.join(SD, "nonexp.mat"), "nonexp")).astype(int))
      if os.path.exists(os.path.join(SD, "context_tr.mat")):
          ctr = lm(os.path.join(SD, "context_tr.mat"), "context_tr")
          used = set()
          for c in range(ctr.shape[0]):
              for j in (0, 1):
                  used |= set(np.atleast_1d(ctr[c, j]).astype(int))
      else:
          used = exp_ | nonexp
      log(f"photostim events from {os.path.relpath(SD, P)}")
      og = TimeIntervals(name="photostim_events",
                         description="LED events. 'photostim' = LED on; 'zero_power_control' = identical trigger at 0 power. "
                                     "Frames are the artifact frames removed from analysis (bad_frames.mat).")
      for c, d in [("event_type", "photostim, zero_power_control or other"), ("context", "context of the T-series"),
                   ("used_in_analysis", "listed in context_tr.mat (or exp/nonexp for spontaneous-only sessions)"),
                   ("ambient_led_setting", "ambient amber LED setting of the T-series (-1 if not recorded)"),
                   ("first_frame", "1-based concatenated frame"), ("last_frame", "1-based concatenated frame")]:
          og.add_column(c, d)
      tsidx = np.searchsorted(off, bf[:, 0], side="left")   # 1-based T-series number
      for i in range(bf.shape[0]):
          k = i + 1
          og.add_row(start_time=ft(bf[i, 0]), stop_time=ft(bf[i, 1]) + 1 / fr,
                     event_type="photostim" if k in exp_ else ("zero_power_control" if k in nonexp else "other"),
                     context=file_ctx.get(int(tsidx[i]), "unknown"), used_in_analysis=k in used,
                     ambient_led_setting=ts_rows[int(tsidx[i]) - 1]["ambient_led_setting"],
                     first_frame=int(bf[i, 0]), last_frame=int(bf[i, 1]))
      nwb.add_time_intervals(og)
      # Nominal LED power as a step function (W): 7.8 mW during photostim pulses, 0 otherwise
      from pynwb.ogen import OptogeneticSeries
      ev = og.to_dataframe()
      ev = ev[ev.event_type == "photostim"].sort_values("start_time")
      if len(ev):
          tt = np.ravel(np.column_stack([ev.start_time.values, ev.stop_time.values]))
          pw = np.ravel(np.column_stack([np.full(len(ev), 0.0078), np.zeros(len(ev))]))
          nwb.add_acquisition(OptogeneticSeries(
              name="LEDPower", data=pw, timestamps=tt, site=site,
              description="Nominal LED power: 7.8 mW (average power at the usual PrairieView setting) from the start "
                          "of each photostim event's artifact frames, 0 W at its end. Zero-power control events stay at "
                          "0 W. Pulse timing is from the imaging artifact frames, so it is frame-resolution (~33 ms)."))

    log("writing")
    with NWBHDF5IO(A.out, "w") as io:
        io.write(nwb)
    import shutil
    shutil.rmtree(TMP, ignore_errors=True)
    if REVIEWER:
        cs_ = {}
        for r_ in trials:
            cs_[r_["context"]] = cs_.get(r_["context"], 0) + 1
        print("  trials per context:", cs_, "| sounds:", len(snd), "| T-series contexts:",
              {c: len(v) for c, v in ctx_files.items()}, "| start source:", ts_rows[0]["start_source"])
    print("wrote", A.out, f"{os.path.getsize(A.out)/1e6:.0f} MB;", n, "cells,", n_frames, "frames,", len(trials), "trials,",
          bf.shape[0], "LED events")


if __name__ == "__main__":
    main()
