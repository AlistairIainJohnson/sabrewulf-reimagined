#!/usr/bin/env python3
"""Arrange Sabre Wulf's Bach motifs & 32-bar exploration theme as multi-track MIDI and render via FluidSynth."""

from __future__ import annotations

import json
import math
import pathlib
import shutil
import subprocess
import sys
import mido
import numpy as np
from scipy.io import wavfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
DATA_PATH = ROOT / "data" / "audio_manifest.json"
SF2_PATH = ROOT / "tools" / "audio_pipeline" / ".soundfonts" / "orchestra.sf2"
OUT_DIR = ROOT / "assets" / "audio" / "music"
SAMPLE_RATE = 44100
Z80_CLOCK = 3500000.0
TICKS_PER_BEAT = 480


def pulses_to_notes(pulses: list[int]) -> list[tuple[float, float]]:
    notes: list[tuple[float, float]] = []
    i = 0
    while i + 1 < len(pulses):
        t_pair = pulses[i] + pulses[i + 1]
        if t_pair <= 0:
            i += 2
            continue
        freq = Z80_CLOCK / float(t_pair)
        dur = float(t_pair) / Z80_CLOCK
        if notes and abs(notes[-1][0] - freq) < 8.0 and freq > 50.0:
            prev_f, prev_d = notes[-1]
            notes[-1] = (prev_f, prev_d + dur)
        else:
            notes.append((freq, dur))
        i += 2
    return notes


def hz_to_midi(freq: float) -> int:
    if freq <= 20.0:
        return 60
    return max(24, min(108, int(round(69.0 + 12.0 * math.log2(freq / 440.0)))))


def build_cue_midi(notes: list[tuple[float, float]], style: str, out_mid: pathlib.Path) -> None:
    mid = mido.MidiFile(ticks_per_beat=TICKS_PER_BEAT)
    tempo_us = 500000 # 120 BPM

    lead = mido.MidiTrack()
    bass = mido.MidiTrack()
    strings = mido.MidiTrack()
    mid.tracks.extend([lead, bass, strings])

    lead.append(mido.MetaMessage("set_tempo", tempo=tempo_us, time=0))

    # GM Programs: 6=Harpsichord, 46=Harp, 73=Flute, 70=Bassoon, 42=Cello, 48=String Ensemble
    if style == "harpsichord":
        lead_prog, bass_prog, pad_prog = 6, 42, 48
    elif style == "harp":
        lead_prog, bass_prog, pad_prog = 46, 73, 48
    elif style == "bassoon":
        lead_prog, bass_prog, pad_prog = 70, 42, 49
    else:
        lead_prog, bass_prog, pad_prog = 73, 60, 48

    lead.append(mido.Message("program_change", channel=0, program=lead_prog, time=0))
    bass.append(mido.Message("program_change", channel=1, program=bass_prog, time=0))
    strings.append(mido.Message("program_change", channel=2, program=pad_prog, time=0))

    ticks_per_sec = TICKS_PER_BEAT * (1_000_000.0 / tempo_us)
    bass_accum = 0
    pad_accum = 0
    for idx, (freq, dur) in enumerate(notes):
        dt = max(12, int(round(dur * ticks_per_sec)))
        if freq < 45.0 or freq > 4000.0:
            bass_accum += dt
            pad_accum += dt
            lead.append(mido.Message("note_off", channel=0, note=60, velocity=0, time=dt))
            continue

        note_num = hz_to_midi(freq)
        vel = 88 if (idx % 4 == 0) else 74
        lead.append(mido.Message("note_on", channel=0, note=note_num, velocity=vel, time=0))
        lead.append(mido.Message("note_off", channel=0, note=note_num, velocity=0, time=dt))

        # Cello/Horn continuo every 4 notes
        if idx % 4 == 0:
            b_note = max(28, note_num - 24)
            bass.append(mido.Message("note_on", channel=1, note=b_note, velocity=76, time=bass_accum))
            bass.append(mido.Message("note_off", channel=1, note=b_note, velocity=0, time=dt * 2))
            bass_accum = 0
        else:
            bass_accum += dt

        # Warm string pad every 8 notes
        if idx % 8 == 0:
            p_note = max(36, note_num - 12)
            strings.append(mido.Message("note_on", channel=2, note=p_note, velocity=58, time=pad_accum))
            strings.append(mido.Message("note_off", channel=2, note=p_note, velocity=0, time=dt * 4))
            pad_accum = 0
        else:
            pad_accum += dt

    mid.save(out_mid)


def build_32bar_exploration_midi(out_mid: pathlib.Path) -> None:
    """Build a 32-bar A-B-A'-C Baroque chamber exploration MIDI (Harpsichord, Cello, Flute, Strings)."""
    mid = mido.MidiFile(ticks_per_beat=TICKS_PER_BEAT)
    tempo_us = 500000 # 120 BPM (1 bar = 1920 ticks = 2.0 s)

    arp_trk = mido.MidiTrack()
    cello_trk = mido.MidiTrack()
    flute_trk = mido.MidiTrack()
    str_trk = mido.MidiTrack()
    mid.tracks.extend([arp_trk, cello_trk, flute_trk, str_trk])

    arp_trk.append(mido.MetaMessage("set_tempo", tempo=tempo_us, time=0))
    arp_trk.append(mido.Message("program_change", channel=0, program=6, time=0))   # Harpsichord
    cello_trk.append(mido.Message("program_change", channel=1, program=42, time=0)) # Cello
    flute_trk.append(mido.Message("program_change", channel=2, program=73, time=0)) # Flute
    str_trk.append(mido.Message("program_change", channel=3, program=48, time=0))   # String Ensemble

    # D minor Baroque progression (MIDI root notes): i - VI - III - VII - iv - i - V - i
    # D3=50, Bb2=46, F3=53, C3=48, G3=55, A3=57
    prog_a = [50, 46, 53, 48, 55, 50, 57, 50]
    prog_b = [53, 48, 55, 50, 46, 55, 57, 57]
    prog_c = [55, 48, 53, 46, 55, 57, 57, 50]
    chords = prog_a + prog_b + prog_a + prog_c

    eighth = TICKS_PER_BEAT // 2 # 240 ticks
    half = TICKS_PER_BEAT * 2    # 960 ticks
    whole = TICKS_PER_BEAT * 4   # 1920 ticks

    flute_rest = 0
    for bar_idx, root in enumerate(chords):
        section = bar_idx // 8 # 0=A, 1=B, 2=A', 3=C
        # Harpsichord 8th-note arpeggio
        offsets = [0, 7, 3, 12, 7, 3, 12, 7]
        if section == 1:
            offsets = [0, 3, 7, 12, 7, 12, 15, 12]
        elif section == 3:
            offsets = [12, 7, 3, 0, 7, 12, 15, 7]
        for step_i, off in enumerate(offsets):
            n = root + 12 + off
            vel = 78 if (step_i % 2 == 0) else 64
            arp_trk.append(mido.Message("note_on", channel=0, note=n, velocity=vel, time=0))
            arp_trk.append(mido.Message("note_off", channel=0, note=n, velocity=0, time=eighth))

        # Cello continuo half notes
        for _beat in (0, 1):
            cn = root - 12
            cello_trk.append(mido.Message("note_on", channel=1, note=cn, velocity=78, time=0))
            cello_trk.append(mido.Message("note_off", channel=1, note=cn, velocity=0, time=half))

        # Warm String Ensemble pad (root + minor/major 3rd + 5th)
        third = 4 if root == 57 else 3 # A major V chord uses C#
        for sn_off in (0, third, 7):
            str_trk.append(mido.Message("note_on", channel=3, note=root + sn_off, velocity=48, time=0))
        str_trk.append(mido.Message("note_off", channel=3, note=root, velocity=0, time=whole))
        for sn_off in (third, 7):
            str_trk.append(mido.Message("note_off", channel=3, note=root + sn_off, velocity=0, time=0))

        # Flute melody in B, A', and C sections
        if section >= 1:
            mel = [12, 15, 19, 12] if section != 3 else [19, 15, 14, 12]
            for mi, moff in enumerate(mel):
                fn = root + 12 + moff + (12 if section == 2 else 0)
                flute_trk.append(mido.Message("note_on", channel=2, note=fn, velocity=74, time=flute_rest if mi == 0 else 0))
                flute_trk.append(mido.Message("note_off", channel=2, note=fn, velocity=0, time=TICKS_PER_BEAT))
            flute_rest = 0
        else:
            flute_rest += whole

    mid.save(out_mid)


def render_midi_to_ogg(mid_path: pathlib.Path, ogg_path: pathlib.Path, fluidsynth: str, oggenc: str) -> None:
    wav_path = ogg_path.with_suffix(".wav")
    subprocess.run(
        [
            fluidsynth, "-ni", "-q", "-g", "0.85",
            "-r", str(SAMPLE_RATE),
            "-F", str(wav_path),
            str(SF2_PATH), str(mid_path),
        ],
        check=True,
    )
    # Normalize peak to -1.5 dB
    sr, data = wavfile.read(wav_path)
    arr = data.astype(np.float64)
    peak = np.max(np.abs(arr))
    if peak > 1e-6:
        arr = arr / peak * (32767.0 * 0.85)
    wavfile.write(wav_path, sr, arr.astype(np.int16))
    subprocess.run([oggenc, "-Q", "-q", "4", str(wav_path), "-o", str(ogg_path)], check=True)
    wav_path.unlink(missing_ok=True)
    mid_path.unlink(missing_ok=True)


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    fluidsynth = shutil.which("fluidsynth")
    oggenc = shutil.which("oggenc")
    if not fluidsynth or not oggenc or not SF2_PATH.exists():
        print(f"ERROR: fluidsynth={fluidsynth}, oggenc={oggenc}, sf2={SF2_PATH.exists()}", file=sys.stderr)
        return 1

    manifest = json.loads(DATA_PATH.read_text(encoding="utf-8"))
    seqs = manifest["beeper_sequences"]
    cues = [
        ("MainTune", "main_tune", "harpsichord"),
        ("StartUpTune", "start_up_tune", "startup"),
        ("PoemTune", "poem_tune", "harp"),
        ("GameOverTune", "game_over_tune", "bassoon"),
    ]
    for src_key, out_stem, style in cues:
        notes = pulses_to_notes(seqs[src_key])
        mid_path = OUT_DIR / f"{out_stem}.mid"
        ogg_path = OUT_DIR / f"{out_stem}.ogg"
        build_cue_midi(notes, style, mid_path)
        render_midi_to_ogg(mid_path, ogg_path, fluidsynth, oggenc)
        print(f"[OK] FluidSynth rendered {ogg_path.name} ({len(notes)} notes)")

    exp_mid = OUT_DIR / "explore_theme.mid"
    exp_ogg = OUT_DIR / "explore_theme.ogg"
    build_32bar_exploration_midi(exp_mid)
    render_midi_to_ogg(exp_mid, exp_ogg, fluidsynth, oggenc)
    print(f"[OK] FluidSynth rendered {exp_ogg.name} (32-bar A-B-A'-C)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
