#!/usr/bin/env python3
"""
Build & verification script for Maxwa's Drone Utilities (@MaxwasDroneUtilities).

1. Synthesizes crisp 16-bit mono 44.1 kHz .wav alert/proximity/UI audio files.
2. Static-checks all SQF scripts, config.cpp / .hpp files, CfgFunctions, and sound paths.
3. Packs each addon under src/ into build/@MaxwasDroneUtilities/addons/<addon>.pbo
   with valid Arma 3 PBO headers (sreV prefix + SHA-1 checksum trailer).
4. Re-reads and verifies every built .pbo and .wav file.
"""

from __future__ import annotations

import hashlib
import math
import os
import re
import shutil
import struct
import subprocess
import sys
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent
SRC_DIR = ROOT / "src"
OUT_MOD = ROOT / "build" / "@MaxwasDroneUtilities"
OUT_ADDONS = OUT_MOD / "addons"

SAMPLE_RATE = 44100


# =============================================================================
# 1. TACTICAL AUDIO SYNTHESIS (16-bit Mono PCM WAV)
# =============================================================================
def write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = bytearray()
    for s in samples:
        clamped = max(-0.96, min(0.96, s))
        pcm.extend(struct.pack("<h", int(round(clamped * 32767))))
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(bytes(pcm))


def tone_burst(
    dur_s: float,
    freq_start: float,
    freq_end: float | None = None,
    amp: float = 0.72,
    harm2: float = 0.16,
    harm3: float = 0.05,
    attack_s: float = 0.004,
    release_s: float = 0.018,
) -> list[float]:
    if freq_end is None:
        freq_end = freq_start
    n = int(round(dur_s * SAMPLE_RATE))
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        frac = i / max(1, n - 1)
        freq = freq_start + (freq_end - freq_start) * frac
        phase += 2.0 * math.pi * freq / SAMPLE_RATE

        # Smooth attack/release envelope
        env = 1.0
        if t < attack_s:
            env = t / max(1e-6, attack_s)
        elif t > dur_s - release_s:
            env = max(0.0, (dur_s - t) / max(1e-6, release_s))
        # Subtle exponential tail for authentic piezo buzzer feel
        env *= math.exp(-1.4 * frac)

        val = (
            math.sin(phase)
            + harm2 * math.sin(2.0 * phase)
            + harm3 * math.sin(3.0 * phase)
        ) / (1.0 + harm2 + harm3)
        out.append(val * amp * env)
    return out


def silence(dur_s: float) -> list[float]:
    return [0.0] * int(round(dur_s * SAMPLE_RATE))


def piezo_burst(
    dur_s: float,
    freq_start: float,
    freq_end: float | None = None,
    amp: float = 0.85,
    grit: float = 2.6,
    am_hz: float = 0.0,
    attack_s: float = 0.0015,
    release_s: float = 0.005,
) -> list[float]:
    """Synthesizes a harsh, industrial military piezo / Bulat / RWR buzzer burst."""
    if freq_end is None:
        freq_end = freq_start
    n = int(round(dur_s * SAMPLE_RATE))
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        frac = i / max(1, n - 1)
        freq = freq_start + (freq_end - freq_start) * frac
        phase += 2.0 * math.pi * freq / SAMPLE_RATE

        # Flat-topped crisp gating (industrial hardware buzzer, not a soft bell)
        env = 1.0
        if t < attack_s:
            env = t / max(1e-6, attack_s)
        elif t > dur_s - release_s:
            env = max(0.0, (dur_s - t) / max(1e-6, release_s))

        # Odd-harmonic piezo core + tanh saturation for biting industrial square edge
        raw = (
            math.sin(phase)
            + 0.42 * math.sin(3.0 * phase)
            + 0.22 * math.sin(5.0 * phase)
            + 0.12 * math.sin(7.0 * phase)
            + 0.18 * math.sin(2.0 * phase)
        )
        shaped = math.tanh(raw * grit)

        if am_hz > 0.0:
            shaped *= 0.78 + 0.22 * math.sin(2.0 * math.pi * am_hz * t)

        out.append(shaped * amp * env)
    return out


def heavy_backup_beep(
    dur_s: float,
    freq_start: float,
    freq_end: float | None = None,
    amp: float = 0.88,
    grit: float = 2.6,
    sub_weight: float = 0.24,
    attack_s: float = 0.0025,
    release_s: float = 0.008,
) -> list[float]:
    """Heavy industrial truck backup-alarm / rugged military warning buzzer (900-1350 Hz)."""
    if freq_end is None:
        freq_end = freq_start
    n = int(round(dur_s * SAMPLE_RATE))
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        frac = i / max(1, n - 1)
        freq = freq_start + (freq_end - freq_start) * frac
        phase += 2.0 * math.pi * freq / SAMPLE_RATE

        env = 1.0
        if t < attack_s:
            env = t / max(1e-6, attack_s)
        elif t > dur_s - release_s:
            env = max(0.0, (dur_s - t) / max(1e-6, release_s))

        # Heavy brassy square/horn core + sub-octave body (classic reversing truck / heavy alarm feel)
        raw = (
            math.sin(phase)
            + sub_weight * math.sin(0.5 * phase)
            + 0.34 * math.sin(2.0 * phase)
            + 0.44 * math.sin(3.0 * phase)
            + 0.16 * math.sin(5.0 * phase)
        )
        shaped = math.tanh(raw * grit)
        out.append(shaped * amp * env)
    return out


def generate_sounds() -> None:
    # =========================================================================
    # MDU DETECTOR SOUNDS (Heavy industrial truck backup-alarm style!)
    # =========================================================================
    det_dir = SRC_DIR / "mdu_detector" / "sounds"
    det_dir.mkdir(parents=True, exist_ok=True)

    # 1) New drone contact alert: 2 heavy, deep industrial horn-beeps (1020 -> 1240 Hz)
    alert_samples = (
        heavy_backup_beep(0.130, 1020.0, 1040.0, amp=0.90, grit=2.8, sub_weight=0.26)
        + silence(0.055)
        + heavy_backup_beep(0.170, 1240.0, 1270.0, amp=0.92, grit=3.0, sub_weight=0.24)
    )
    write_wav(det_dir / "mdu_alert_new.wav", alert_samples)

    # 2) Proximity Far: deep, steady truck backup-beeper block tone (920 Hz)
    write_wav(
        det_dir / "mdu_beep_far.wav",
        heavy_backup_beep(0.108, 920.0, 915.0, amp=0.78, grit=2.3, sub_weight=0.28),
    )

    # 3) Proximity Mid: heavier urgent backup-alarm tone (1120 Hz)
    write_wav(
        det_dir / "mdu_beep_mid.wav",
        heavy_backup_beep(0.118, 1120.0, 1135.0, amp=0.86, grit=2.7, sub_weight=0.24),
    )

    # 4) Proximity Near (<140m): urgent double heavy industrial warning alarm (1290 Hz)
    near_samples = (
        heavy_backup_beep(0.074, 1280.0, 1310.0, amp=0.93, grit=3.1, sub_weight=0.22)
        + silence(0.032)
        + heavy_backup_beep(0.082, 1340.0, 1320.0, amp=0.94, grit=3.2, sub_weight=0.22)
    )
    write_wav(det_dir / "mdu_beep_near.wav", near_samples)

    # 5) Crisp mechanical micro-switch button click for UI
    click_n = int(round(0.020 * SAMPLE_RATE))
    click_samples = []
    for i in range(click_n):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 210.0)
        val = (0.65 * math.sin(2.0 * math.pi * 1650.0 * t) + 0.35 * math.sin(2.0 * math.pi * 4100.0 * t)) * env * 0.65
        click_samples.append(val)
    write_wav(det_dir / "mdu_ui_click.wav", click_samples)

    # 6) Scanner RF video-lock ping (clean directional lock chime)
    scan_lock = (
        tone_burst(0.055, 1480.0, 1760.0, amp=0.70, harm2=0.18, harm3=0.06, attack_s=0.002, release_s=0.012)
        + silence(0.022)
        + tone_burst(0.085, 2240.0, 2320.0, amp=0.74, harm2=0.14, harm3=0.05, attack_s=0.002, release_s=0.025)
    )
    write_wav(det_dir / "mdu_scan_lock.wav", scan_lock)

    # 7) FOB / C-RAM Static Drone Alarm Klaxon (~2.35s resonant dual rising/falling air-raid klaxon)
    def cram_whoop(dur_s: float) -> list[float]:
        n = int(round(dur_s * SAMPLE_RATE))
        out = []
        ph1 = ph2 = 0.0
        for i in range(n):
            t = i / SAMPLE_RATE
            frac = i / max(1, n - 1)
            # Sweeps 460 -> 820 Hz (first 62%) then drops 820 -> 510 Hz (classic FOB C-RAM siren!)
            if frac < 0.62:
                u = frac / 0.62
                f = 460.0 + 360.0 * (u ** 0.85)
            else:
                u = (frac - 0.62) / 0.38
                f = 820.0 - 310.0 * (u ** 1.1)
            ph1 += 2.0 * math.pi * f / SAMPLE_RATE
            ph2 += 2.0 * math.pi * (f * 1.498) / SAMPLE_RATE  # power-fifth industrial horn overtone
            env = 1.0
            if t < 0.025:
                env = t / 0.025
            elif t > dur_s - 0.06:
                env = max(0.0, (dur_s - t) / 0.06)
            horn = (
                math.sin(ph1)
                + 0.45 * math.sin(2.0 * ph1)
                + 0.32 * math.sin(3.0 * ph1)
                + 0.22 * math.sin(ph2)
            )
            out.append(math.tanh(horn * 2.2) * 0.90 * env)
        return out

    write_wav(det_dir / "mdu_alarm_cram.wav", cram_whoop(1.08) + silence(0.14) + cram_whoop(1.08))

    # 8) Fast Tactical Radar Warning Klaxon (~1.55s urgent 4-pulse base drone alarm)
    radar_alarm = []
    for k in range(4):
        f0 = 960.0 if k % 2 == 0 else 1220.0
        radar_alarm += heavy_backup_beep(0.24, f0, f0 + 35.0, amp=0.90, grit=2.9, sub_weight=0.28)
        radar_alarm += silence(0.13)
    write_wav(det_dir / "mdu_alarm_radar.wav", radar_alarm)

    # =========================================================================
    # MDU JAMMER & ANTI-DRONE GUN SOUNDS
    # =========================================================================
    jam_dir = SRC_DIR / "mdu_jammer" / "sounds"
    jam_dir.mkdir(parents=True, exist_ok=True)

    # Jammer power-up whine + relay clack
    jam_on = (
        piezo_burst(0.025, 420.0, 380.0, amp=0.70, grit=3.0)
        + silence(0.015)
        + tone_burst(0.240, 260.0, 1480.0, amp=0.78, harm2=0.35, harm3=0.18, attack_s=0.01, release_s=0.04)
    )
    write_wav(jam_dir / "mdu_jammer_on.wav", jam_on)

    # Jammer power-down drop
    jam_off = tone_burst(0.230, 1380.0, 220.0, amp=0.76, harm2=0.30, harm3=0.15, attack_s=0.005, release_s=0.05)
    write_wav(jam_dir / "mdu_jammer_off.wav", jam_off)

    # Subtle industrial RF transformer hum (650 ms)
    hum_n = int(round(0.65 * SAMPLE_RATE))
    hum_samples = []
    for i in range(hum_n):
        t = i / SAMPLE_RATE
        env = math.sin(math.pi * (i / max(1, hum_n - 1))) ** 0.45
        val = (
            0.55 * math.sin(2.0 * math.pi * 118.0 * t)
            + 0.28 * math.sin(2.0 * math.pi * 236.0 * t)
            + 0.14 * math.sin(2.0 * math.pi * 354.0 * t)
            + 0.08 * math.sin(2.0 * math.pi * 1180.0 * t)
        ) * env * 0.48
        hum_samples.append(val)
    write_wav(jam_dir / "mdu_jammer_hum.wav", hum_samples)

    # Anti-Drone Gun directional EMP / magnetron RF pulse (deep 115Hz sub-punch + biting RF sweep)
    emp_n = int(round(0.24 * SAMPLE_RATE))
    emp_samples = []
    phase = 0.0
    sub_phase = 0.0
    for i in range(emp_n):
        t = i / SAMPLE_RATE
        frac = i / max(1, emp_n - 1)
        freq = 1080.0 - 760.0 * (frac ** 0.85) + 125.0 * math.sin(2.0 * math.pi * 52.0 * t)
        sub_f = 135.0 - 55.0 * frac
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        sub_phase += 2.0 * math.pi * sub_f / SAMPLE_RATE
        env = (1.0 if t > 0.003 else t / 0.003) * math.exp(-2.8 * frac)
        core = (
            math.sin(phase)
            + 0.48 * math.sin(3.0 * phase)
            + 0.22 * math.sin(5.0 * phase)
            + 0.65 * math.sin(sub_phase)
        )
        buzz = math.tanh(core * 2.4)
        emp_samples.append(buzz * 0.86 * env)
    write_wav(jam_dir / "mdu_emp_pulse.wav", emp_samples)

    # Mechanical bayonet antenna swap clack + brief electronic readiness chirp
    swap_n = int(round(0.045 * SAMPLE_RATE))
    swap_clack = []
    for i in range(swap_n):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 95.0)
        val = (
            0.55 * math.sin(2.0 * math.pi * 620.0 * t)
            + 0.35 * math.sin(2.0 * math.pi * 1850.0 * t)
            + 0.25 * math.sin(2.0 * math.pi * 3400.0 * t)
        ) * env * 0.78
        swap_clack.append(val)
    swap_samples = (
        swap_clack
        + silence(0.045)
        + piezo_burst(0.028, 920.0, 1280.0, amp=0.62, grit=2.1)
    )
    write_wav(jam_dir / "mdu_antenna_swap.wav", swap_samples)

    # Blocking empty-battery error buzzer (low descending double BUZZ-BUZZ, 430 -> 285 Hz)
    empty_buzz = (
        heavy_backup_beep(0.145, 430.0, 390.0, amp=0.90, grit=3.4, sub_weight=0.35)
        + silence(0.050)
        + heavy_backup_beep(0.185, 315.0, 265.0, amp=0.92, grit=3.6, sub_weight=0.38)
    )
    write_wav(jam_dir / "mdu_battery_empty.wav", empty_buzz)

    # C-UAS Optical Seeker low raspy Stinger-style acquire growl (~310 ms)
    seek_n = int(round(0.31 * SAMPLE_RATE))
    seek_samples = []
    for i in range(seek_n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.012) * min(1.0, (0.31 - t) / 0.018)
        mod = 0.65 + 0.35 * math.sin(2.0 * math.pi * 24.0 * t)
        core = (
            0.58 * math.sin(2.0 * math.pi * 245.0 * t)
            + 0.34 * math.sin(2.0 * math.pi * 490.0 * t)
            + 0.24 * math.sin(2.0 * math.pi * 735.0 * t)
            + 0.14 * math.sin(2.0 * math.pi * 1225.0 * t)
        )
        seek_samples.append(math.tanh(core * 2.1) * mod * env * 0.62)
    write_wav(jam_dir / "mdu_cuas_seek.wav", seek_samples)

    # C-UAS Optical Seeker bright steady high-pitch Stinger lock tone (~290 ms)
    lock_n = int(round(0.29 * SAMPLE_RATE))
    lock_samples = []
    for i in range(lock_n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.008) * min(1.0, (0.29 - t) / 0.014)
        shimmer = 0.88 + 0.12 * math.sin(2.0 * math.pi * 14.0 * t)
        core = (
            0.66 * math.sin(2.0 * math.pi * 1680.0 * t)
            + 0.28 * math.sin(2.0 * math.pi * 2520.0 * t)
            + 0.12 * math.sin(2.0 * math.pi * 3360.0 * t)
        )
        lock_samples.append(math.tanh(core * 1.55) * shimmer * env * 0.72)
    write_wav(jam_dir / "mdu_cuas_lock.wav", lock_samples)

    # =========================================================================
    # MDU HIJACK CONFIRMATION SOUND
    # =========================================================================
    hij_dir = SRC_DIR / "mdu_hijack" / "sounds"
    hij_dir.mkdir(parents=True, exist_ok=True)
    hij_ok = (
        piezo_burst(0.060, 1600.0, 1600.0, amp=0.76, grit=2.0)
        + silence(0.030)
        + piezo_burst(0.060, 2150.0, 2150.0, amp=0.80, grit=2.0)
        + silence(0.030)
        + piezo_burst(0.110, 2880.0, 2940.0, amp=0.85, grit=2.2)
    )
    write_wav(hij_dir / "mdu_hijack_ok.wav", hij_ok)

    # Hijack Antenna digital FSK data-link handshake burst (distinct modem/packet chirp in 3D)
    fsk_freqs = [1320.0, 1980.0, 1480.0, 2260.0, 1620.0, 2440.0, 1980.0]
    hij_tx = []
    for idx, f_hz in enumerate(fsk_freqs):
        hij_tx += piezo_burst(0.026, f_hz, f_hz + (40.0 if idx % 2 else -30.0), amp=0.68, grit=2.1)
        hij_tx += silence(0.008)
    write_wav(hij_dir / "mdu_hijack_tx.wav", hij_tx)

    # High-Energy Laser / Optical Dazzler subtle high-tech capacitor hum (0.48s)
    laser_n = int(round(0.48 * SAMPLE_RATE))
    laser_samples: list[float] = []
    p1 = p2 = 0.0
    for i in range(laser_n):
        t = i / SAMPLE_RATE
        env = min(1.0, t / 0.03) * min(1.0, (0.48 - t) / 0.05)
        f1 = 1860.0 + 95.0 * math.sin(2.0 * math.pi * 14.0 * t)
        f2 = 240.0
        p1 += 2.0 * math.pi * f1 / SAMPLE_RATE
        p2 += 2.0 * math.pi * f2 / SAMPLE_RATE
        v = (0.38 * math.sin(p1) + 0.14 * math.sin(2.0 * p1) + 0.28 * math.sin(p2)) * env * 0.62
        laser_samples.append(v)
    write_wav(jam_dir / "mdu_laser_hum.wav", laser_samples)

    # Disposable Anti-Drone Net Launcher Tube: heavy 12GA blank/pyro-mortar BOOF-CRACK + net whip (~520ms)
    net_n = int(round(0.52 * SAMPLE_RATE))
    net_samples: list[float] = []
    rng_state = 0x5E7C0AE7
    lp_noise = 0.0
    bp_noise = 0.0
    thump_phase = 0.0
    sub_phase = 0.0
    for i in range(net_n):
        t = i / SAMPLE_RATE
        # Deterministic fast LCG white noise [-1, 1]
        rng_state = (1664525 * rng_state + 1013904223) & 0xFFFFFFFF
        wn = ((rng_state >> 16) / 32767.5) - 1.0
        lp_noise = 0.80 * lp_noise + 0.20 * wn
        bp_noise = 0.55 * bp_noise + 0.45 * (wn - lp_noise)

        val = 0.0
        # 0..12ms: sharp igniter twist-snap
        if t < 0.012:
            click_env = math.exp(-t * 250.0)
            val += (0.55 * math.sin(2.0 * math.pi * 2100.0 * t) + 0.45 * math.sin(2.0 * math.pi * 3800.0 * t)) * click_env * 0.48
        # 14..520ms: deep punchy pyro-mortar BOOF-CRACK (like real handheld net-gun!) + wide pressure tail
        if t >= 0.014:
            tp = t - 0.014
            thump_f = 42.0 + 145.0 * math.exp(-tp * 22.0)
            sub_f = 34.0 + 55.0 * math.exp(-tp * 14.0)
            thump_phase += 2.0 * math.pi * thump_f / SAMPLE_RATE
            sub_phase += 2.0 * math.pi * sub_f / SAMPLE_RATE

            thump_env = min(1.0, tp / 0.0020) * math.exp(-tp * 9.5)
            crack_env = min(1.0, tp / 0.0008) * math.exp(-tp * 28.0)
            blast_env = min(1.0, tp / 0.0040) * math.exp(-tp * 7.2)
            whoosh_env = min(1.0, max(0.0, (tp - 0.045) / 0.055)) * math.exp(-max(0.0, tp - 0.045) * 6.5)

            punch = math.tanh((0.95 * math.sin(thump_phase) + 0.65 * math.sin(sub_phase) + 0.35 * math.sin(2.0 * thump_phase)) * 2.3)
            val += punch * thump_env * 0.92
            val += (0.65 * wn + 0.55 * bp_noise) * crack_env * 0.88
            val += lp_noise * blast_env * 0.52
            val += bp_noise * whoosh_env * 0.34
        net_samples.append(max(-0.96, min(0.96, val)))
    write_wav(jam_dir / "mdu_net_launch.wav", net_samples)

    # 40mm Pike SAL 2nd-stage rocket motor ignition (sharp propellant crack + roaring rocket whoosh, ~820ms)
    pike_n = int(round(0.82 * SAMPLE_RATE))
    pike_samples: list[float] = []
    rng_p = 0x91CE40AA
    lp_p = 0.0
    bp_p = 0.0
    roar_ph = 0.0
    for i in range(pike_n):
        t = i / SAMPLE_RATE
        rng_p = (1664525 * rng_p + 1013904223) & 0xFFFFFFFF
        wn = ((rng_p >> 16) / 32767.5) - 1.0
        lp_p = 0.84 * lp_p + 0.16 * wn
        bp_p = 0.62 * bp_p + 0.38 * (wn - lp_p)

        roar_f = 95.0 + 185.0 * math.exp(-t * 4.5)
        roar_ph += 2.0 * math.pi * roar_f / SAMPLE_RATE
        ign_crack = min(1.0, t / 0.0018) * math.exp(-t * 24.0)
        motor_env = min(1.0, t / 0.018) * math.exp(-t * 2.55)
        val = (
            (0.75 * wn + 0.55 * bp_p) * ign_crack * 0.82
            + (0.72 * lp_p + 0.68 * bp_p + 0.32 * math.tanh(math.sin(roar_ph) * 2.0)) * motor_env * 0.84
        )
        pike_samples.append(max(-0.96, min(0.96, val)))
    write_wav(jam_dir / "mdu_pike_ignite.wav", pike_samples)

    # =========================================================================
    # MDU AI GRENADE DROP SOUND (Servo click + faint falling whistle)
    # =========================================================================
    ai_dir = SRC_DIR / "mdu_ai" / "sounds"
    ai_dir.mkdir(parents=True, exist_ok=True)
    drop_samples = (
        piezo_burst(0.018, 1250.0, 900.0, amp=0.65, grit=2.4)
        + silence(0.012)
        + tone_burst(0.380, 1650.0, 620.0, amp=0.45, harm2=0.10, harm3=0.02, attack_s=0.03, release_s=0.12)
    )
    write_wav(ai_dir / "mdu_grenade_drop.wav", drop_samples)


# =============================================================================
# 2. STATIC VALIDATION (SQF, CONFIG.CPP, CFGFUNCTIONS, SOUND PATHS)
# =============================================================================
def strip_comments_and_strings(code: str, is_config: bool = False) -> str:
    """Replaces comments and string literals with spaces while preserving line count."""
    out: list[str] = []
    i = 0
    n = len(code)
    while i < n:
        ch = code[i]
        nxt = code[i + 1] if i + 1 < n else ""
        # Line comment //
        if ch == "/" and nxt == "/":
            while i < n and code[i] != "\n":
                out.append(" ")
                i += 1
            continue
        # Block comment /* ... */
        if ch == "/" and nxt == "*":
            out.append("  ")
            i += 2
            while i < n - 1 and not (code[i] == "*" and code[i + 1] == "/"):
                out.append("\n" if code[i] == "\n" else " ")
                i += 1
            if i < n - 1:
                out.append("  ")
                i += 2
            continue
        # Double-quoted string ("" escaped inside SQF/config)
        if ch == '"':
            out.append(" ")
            i += 1
            while i < n:
                if code[i] == '"':
                    if i + 1 < n and code[i + 1] == '"':
                        out.append("  ")
                        i += 2
                        continue
                    out.append(" ")
                    i += 1
                    break
                out.append("\n" if code[i] == "\n" else " ")
                i += 1
            continue
        # Single-quoted string in SQF
        if not is_config and ch == "'":
            out.append(" ")
            i += 1
            while i < n:
                if code[i] == "'":
                    if i + 1 < n and code[i + 1] == "'":
                        out.append("  ")
                        i += 2
                        continue
                    out.append(" ")
                    i += 1
                    break
                out.append("\n" if code[i] == "\n" else " ")
                i += 1
            continue
        # Preprocessor lines (#include, #define, etc.)
        if ch == "#" and (i == 0 or code[i - 1] == "\n"):
            while i < n and code[i] != "\n":
                out.append(" ")
                i += 1
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def check_balanced_delimiters(path: Path, is_config: bool = False) -> list[str]:
    errors: list[str] = []
    raw = path.read_text(encoding="utf-8")
    cleaned = strip_comments_and_strings(raw, is_config=is_config)
    stack: list[tuple[str, int]] = []
    pairs = {"{": "}", "[": "]", "(": ")"}
    closing = {v: k for k, v in pairs.items()}
    line = 1
    for ch in cleaned:
        if ch == "\n":
            line += 1
        elif ch in pairs:
            stack.append((ch, line))
        elif ch in closing:
            if not stack:
                errors.append(f"{path.name}:{line}: unexpected closing '{ch}'")
            else:
                top, top_line = stack.pop()
                if top != closing[ch]:
                    errors.append(f"{path.name}:{line}: mismatched '{top}' (line {top_line}) with '{ch}'")
    for top, top_line in stack:
        errors.append(f"{path.name}:{top_line}: unclosed '{top}'")
    return errors


def validate_addons(addon_dirs: list[Path]) -> list[str]:
    errors: list[str] = []
    all_virtual_files: set[str] = set()

    for addon in addon_dirs:
        prefix_file = addon / "$PBOPREFIX$"
        if not prefix_file.is_file():
            errors.append(f"{addon.name}: missing $PBOPREFIX$")
            continue
        prefix = prefix_file.read_text(encoding="utf-8").strip()
        for f in addon.rglob("*"):
            if f.is_file():
                rel = f.relative_to(addon).as_posix().replace("/", "\\")
                all_virtual_files.add(f"{prefix}\\{rel}".lower())

    for addon in addon_dirs:
        prefix = (addon / "$PBOPREFIX$").read_text(encoding="utf-8").strip()
        cfg = addon / "config.cpp"
        if not cfg.is_file():
            errors.append(f"{addon.name}: missing config.cpp")
            continue

        for f in list(addon.rglob("*.cpp")) + list(addon.rglob("*.hpp")):
            errors.extend(check_balanced_delimiters(f, is_config=True))

        for f in addon.rglob("*.sqf"):
            errors.extend(check_balanced_delimiters(f, is_config=False))

        # Check #include targets inside config.cpp
        cfg_txt = cfg.read_text(encoding="utf-8")
        for inc in re.findall(r'#include\s+"([^"]+)"', cfg_txt):
            if not inc.startswith("\\"):
                inc_path = addon / inc.replace("\\", "/")
                if not inc_path.is_file():
                    errors.append(f"{addon.name}/config.cpp: missing #include target '{inc}'")

        # Check CfgFunctions entries match real fn_<name>.sqf files
        fn_blocks = re.findall(r'file\s*=\s*"\\([^"]+)";([^}]+)\}', cfg_txt, re.DOTALL)
        for vdir, body in fn_blocks:
            for fn_name in re.findall(r'class\s+([A-Za-z0-9_]+)\s*\{', body):
                expected = f"{vdir}\\fn_{fn_name}.sqf".lower()
                if expected not in all_virtual_files:
                    errors.append(f"{addon.name}/config.cpp: CfgFunctions entry '{fn_name}' missing file '{expected}'")

        # Check CfgSounds & playSound3D paths (must NOT have leading backslash and must exist)
        for snd_path in re.findall(r'sound\[\]\s*=\s*\{\s*"([^"]+\.(?:wav|wss|ogg))"', cfg_txt, re.IGNORECASE):
            if snd_path.startswith("\\"):
                errors.append(f"{addon.name}/config.cpp: CfgSounds path should not start with backslash: '{snd_path}'")
            elif snd_path.lower() not in all_virtual_files:
                errors.append(f"{addon.name}/config.cpp: missing CfgSounds file '{snd_path}'")

        for sqf in addon.rglob("*.sqf"):
            sqf_txt = sqf.read_text(encoding="utf-8")
            for p3d in re.findall(r'playSound3D\s*\[\s*"([^"]+)"', sqf_txt):
                if p3d.startswith("\\") and not p3d.lower().startswith("\\a3\\"):
                    errors.append(f"{sqf.name}: playSound3D addon path must NOT have leading backslash: '{p3d}'")
                elif not p3d.lower().startswith(("a3\\", "\\a3\\")):
                    if p3d.lower() not in all_virtual_files:
                        errors.append(f"{sqf.name}: playSound3D references missing file '{p3d}'")
            for p_wav in re.findall(r'"(mdu_[^"]+\.wav)"', sqf_txt, re.IGNORECASE):
                if p_wav.lower() not in all_virtual_files:
                    errors.append(f"{sqf.name}: references missing wav '{p_wav}'")

        # Verify WAV format & non-silent peak
        for wf_path in addon.rglob("*.wav"):
            with wave.open(str(wf_path), "rb") as wf:
                if wf.getnchannels() != 1 or wf.getsampwidth() != 2 or wf.getframerate() != SAMPLE_RATE:
                    errors.append(f"{wf_path.name}: expected Mono 16-bit {SAMPLE_RATE}Hz WAV")
                if wf.getnframes() < 100:
                    errors.append(f"{wf_path.name}: WAV is too short ({wf.getnframes()} frames)")
                frames = wf.readframes(wf.getnframes())
                samples = struct.unpack("<" + "h" * wf.getnframes(), frames)
                peak = max(abs(x) for x in samples) / 32767.0
                if peak < 0.05 or peak > 0.99:
                    errors.append(f"{wf_path.name}: unusual peak amplitude {peak:.3f}")

    # Cross-addon symbol audit: functions, CBA settings, CfgSounds, and UI classes
    defined_fns: set[str] = set()
    for addon in addon_dirs:
        cfg = addon / "config.cpp"
        if cfg.is_file():
            txt = cfg.read_text(encoding="utf-8")
            for blk in re.findall(r"class\s+MDU\s*\{.*?\n\};", txt, re.DOTALL):
                for fn in re.findall(r"class\s+([A-Za-z0-9_]+)\s*\{", blk):
                    if fn not in ("MDU", "Core", "Detector", "Modules", "Jammer", "Hijack", "AI"):
                        defined_fns.add("MDU_fnc_" + fn)
        for sqf in addon.rglob("*.sqf"):
            for fn in re.findall(r"(MDU_fnc_[A-Za-z0-9_]+)\s*=", sqf.read_text(encoding="utf-8")):
                defined_fns.add(fn)

    for addon in addon_dirs:
        for f in list(addon.rglob("*.sqf")) + list(addon.rglob("*.cpp")) + list(addon.rglob("*.hpp")):
            txt = f.read_text(encoding="utf-8")
            for fn in sorted(set(re.findall(r"MDU_fnc_[A-Za-z0-9_]+", txt))):
                if fn not in defined_fns:
                    errors.append(f"{addon.name}/{f.name}: references undefined function '{fn}'")

    # CBA settings cross-check
    reg_settings: set[str] = set()
    for addon in addon_dirs:
        for sqf in addon.rglob("*.sqf"):
            txt = sqf.read_text(encoding="utf-8")
            for s in re.findall(r'"(mdu_[a-z]+_[A-Za-z0-9_]+)"\s*,\s*"(?:CHECKBOX|SLIDER|LIST|EDITBOX)"', txt):
                reg_settings.add(s)

    for addon in addon_dirs:
        for sqf in addon.rglob("*.sqf"):
            txt = sqf.read_text(encoding="utf-8")
            for s in sorted(set(re.findall(r'missionNamespace\s+getVariable\s*\[\s*"(mdu_(?:core|detector|jammer|hijack|ai)_[A-Za-z0-9_]+)"', txt))):
                if s not in reg_settings and not s.endswith(("Init", "Done", "Parsed", "Cache", "Time", "Sources")):
                    errors.append(f"{addon.name}/{sqf.name}: references unregistered CBA setting '{s}'")

    # CfgSounds & UI classes cross-check
    cfg_sounds: set[str] = set()
    ui_classes: set[str] = set()
    for addon in addon_dirs:
        for f in list(addon.rglob("*.cpp")) + list(addon.rglob("*.hpp")):
            txt = f.read_text(encoding="utf-8")
            for snd in re.findall(r"class\s+(MDU_[A-Za-z0-9_]+)\s*\{\s*name\s*=", txt):
                cfg_sounds.add(snd)
            for cls in re.findall(r"class\s+(MDU_[A-Za-z0-9_]+)", txt):
                ui_classes.add(cls)

    for addon in addon_dirs:
        for sqf in addon.rglob("*.sqf"):
            txt = sqf.read_text(encoding="utf-8")
            for snd in re.findall(r'playSound\s+"([^"]+)"', txt):
                if snd not in cfg_sounds:
                    errors.append(f"{addon.name}/{sqf.name}: playSound references unknown CfgSounds '{snd}'")
            for cls in re.findall(r'(?:ctrlCreate\s*\[\s*|createDialog\s+|cutRsc\s*\[\s*)"(MDU_[^"]+)"', txt):
                if cls not in ui_classes:
                    errors.append(f"{addon.name}/{sqf.name}: references unknown UI class '{cls}'")

    return errors


# =============================================================================
# 3. ARMA 3 PBO PACKER & VERIFIER
# =============================================================================
def pack_pbo(addon_dir: Path, out_pbo: Path) -> int:
    prefix = (addon_dir / "$PBOPREFIX$").read_text(encoding="utf-8").strip()

    files: list[tuple[str, bytes, int]] = []
    for path in sorted(addon_dir.rglob("*"), key=lambda p: p.relative_to(addon_dir).as_posix().lower()):
        if not path.is_file():
            continue
        rel_win = path.relative_to(addon_dir).as_posix().replace("/", "\\")
        raw = path.read_bytes()
        mtime = int(path.stat().st_mtime)
        files.append((rel_win, raw, mtime))

    buf = bytearray()

    # Header Entry 0: sreV product/properties header
    buf.extend(b"\x00")
    buf.extend(b"sreV")
    buf.extend(struct.pack("<IIII", 0, 0, 0, 0))
    buf.extend(b"prefix\x00" + prefix.encode("ascii") + b"\x00")
    buf.extend(b"\x00")  # End of properties key-value list

    # File directory entries
    for rel_win, raw, mtime in files:
        buf.extend(rel_win.encode("ascii") + b"\x00")
        buf.extend(struct.pack("<IIIII", 0, 0, 0, mtime, len(raw)))

    # End-of-header empty sentinel entry (21 zero bytes)
    buf.extend(b"\x00" + struct.pack("<IIIII", 0, 0, 0, 0, 0))

    # File data payloads
    for _, raw, _ in files:
        buf.extend(raw)

    # SHA-1 checksum trailer
    digest = hashlib.sha1(buf).digest()
    buf.extend(b"\x00" + digest)

    out_pbo.parent.mkdir(parents=True, exist_ok=True)
    out_pbo.write_bytes(bytes(buf))
    return len(files)


def verify_pbo(pbo_path: Path, expected_prefix: str) -> tuple[bool, str]:
    data = pbo_path.read_bytes()
    pos = 0
    props: dict[str, str] = {}
    entries: list[tuple[str, int]] = []

    while True:
        z = data.index(b"\x00", pos)
        name = data[pos:z].decode("ascii")
        pos = z + 1
        packing, orig, res, ts, size = struct.unpack_from("<IIIII", data, pos)
        pos += 20
        if packing == 0x56657273:  # sreV
            while True:
                z1 = data.index(b"\x00", pos)
                k = data[pos:z1].decode("ascii")
                pos = z1 + 1
                if k == "":
                    break
                z2 = data.index(b"\x00", pos)
                v = data[pos:z2].decode("ascii")
                pos = z2 + 1
                props[k] = v
            continue
        if name == "" and size == 0:
            break
        entries.append((name, size))

    data_end = pos + sum(sz for _, sz in entries)
    trailer = data[data_end:]
    if len(trailer) != 21 or trailer[0:1] != b"\x00":
        return False, f"invalid trailer length ({len(trailer)})"
    calc_sha1 = hashlib.sha1(data[:data_end]).digest()
    if trailer[1:21] != calc_sha1:
        return False, "SHA-1 mismatch"
    if props.get("prefix") != expected_prefix:
        return False, f"prefix mismatch ({props.get('prefix')} != {expected_prefix})"

    # Byte-for-byte payload roundtrip check against source files
    addon_dir = SRC_DIR / pbo_path.stem
    offset = pos
    for name, size in entries:
        payload = data[offset : offset + size]
        offset += size
        src_file = addon_dir / name.replace("\\", "/")
        if not src_file.is_file() or payload != src_file.read_bytes():
            return False, f"payload mismatch for {name}"

    return True, f"OK ({len(entries)} files, {len(data):,} bytes, prefix={expected_prefix}, SHA-1 & roundtrip verified)"


def generate_textures() -> int:
    """Synthesizes all 38 pure-Python .paa textures, icons & mod logo (skips if already up-to-date)."""
    tools_dir = ROOT / "tools"
    gen_script = tools_dir / "gen_textures.py"
    marker = SRC_DIR / "mdu_jammer" / "data" / "mdu_net_tube_ca.paa"
    marker2 = ROOT / "logo_mdu_ca.paa"
    if marker.exists() and marker2.exists() and marker.stat().st_mtime >= gen_script.stat().st_mtime:
        jam_n = len(list((SRC_DIR / "mdu_jammer" / "data").glob("*.paa")))
        det_n = len(list((SRC_DIR / "mdu_detector" / "data").glob("*.paa")))
        if (jam_n + det_n) >= 41:
            return jam_n + det_n
    if str(tools_dir) not in sys.path:
        sys.path.insert(0, str(tools_dir))
    import gen_textures
    return gen_textures.generate_all(SRC_DIR)


def main() -> int:
    print("=== Maxwa's Drone Utilities (MDU) Build Pipeline ===")
    generate_sounds()
    n_wav = len(list(SRC_DIR.rglob("*.wav")))
    n_tex = generate_textures()
    print(f"[1/4] Synthesized {n_wav} .wav audio files + {n_tex} .paa textures & icons.")

    addon_dirs = sorted([d for d in SRC_DIR.iterdir() if d.is_dir() and d.name.startswith("mdu_")])
    if not addon_dirs:
        print("ERROR: No mdu_* addons found in src/")
        return 1

    print(f"[2/4] Running static audit across {len(addon_dirs)} addons...")
    errors = validate_addons(addon_dirs)
    if errors:
        print("VALIDATION FAILED:")
        for e in errors:
            print("  - " + e)
        return 1
    print("      Static audit passed with 0 errors.")

    print("[3/4] Packing .pbo archives...")
    OUT_ADDONS.mkdir(parents=True, exist_ok=True)
    root_addons = ROOT / "addons"
    root_addons.mkdir(parents=True, exist_ok=True)
    for meta_f in ("mod.cpp", "logo_mdu_ca.paa", "README.md", "MANUAL.md", "CHANGELOG.md", "REALISM_AND_ARCHITECTURE.md"):
        src_m = ROOT / meta_f
        if src_m.exists():
            shutil.copy2(src_m, OUT_MOD / meta_f)
    src_bikey = ROOT / "keys" / "mdu_v1.bikey"
    if src_bikey.exists():
        (OUT_MOD / "keys").mkdir(parents=True, exist_ok=True)
        shutil.copy2(src_bikey, OUT_MOD / "keys" / "mdu_v1.bikey")

    locked_files: list[str] = []
    for addon in addon_dirs:
        out_pbo = OUT_ADDONS / f"{addon.name}.pbo"
        nfiles = pack_pbo(addon, out_pbo)
        try:
            shutil.copy2(out_pbo, root_addons / out_pbo.name)
            print(f"      Packed {out_pbo.name} ({nfiles} files) -> build/@MaxwasDroneUtilities/addons & addons/")
        except PermissionError:
            locked_files.append(out_pbo.name)
            print(f"      Packed {out_pbo.name} ({nfiles} files) -> build/@MaxwasDroneUtilities/addons (LOCKED in addons/ - Arma 3 running)")

    print("[4/4] Verifying built .pbo archives...")
    all_ok = True
    for addon in addon_dirs:
        expected_prefix = (addon / "$PBOPREFIX$").read_text(encoding="utf-8").strip()
        out_pbo = OUT_ADDONS / f"{addon.name}.pbo"
        ok, msg = verify_pbo(out_pbo, expected_prefix)
        print(f"      {out_pbo.name}: {msg}")
        if not ok:
            all_ok = False

    if not all_ok:
        return 1

    # Optional automatic PBO signing when Arma 3 Tools DSSignFile + local private key are present
    ds_sign = Path(r"C:\Program Files (x86)\Steam\steamapps\common\Arma 3 Tools\DSSignFile\DSSignFile.exe")
    priv_key = ROOT.parent / "_mdu_private_keys" / "mdu_v1.biprivatekey"
    if ds_sign.is_file() and priv_key.is_file():
        signed_n = 0
        for addon in addon_dirs:
            out_pbo = OUT_ADDONS / f"{addon.name}.pbo"
            res = subprocess.run([str(ds_sign), str(priv_key), str(out_pbo)], capture_output=True)
            sig = Path(str(out_pbo) + ".mdu_v1.bisign")
            if res.returncode == 0 and sig.exists():
                signed_n += 1
                try:
                    shutil.copy2(sig, root_addons / sig.name)
                except PermissionError:
                    pass
        print(f"      Signed {signed_n}/{len(addon_dirs)} .pbo archives with mdu_v1.bikey (verifySignatures=2 ready).")

    if locked_files:
        print(f"\nPARTIAL COPY: Arma 3 is currently locking {', '.join(locked_files)} in addons/.")
        print("Close Arma 3 and re-run `python build.py` to copy the verified PBOs into addons/.")
        return 2

    print(f"\nBUILD SUCCEEDED! Local Mod ready at:\n  {OUT_MOD}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
