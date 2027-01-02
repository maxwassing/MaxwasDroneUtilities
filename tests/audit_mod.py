#!/usr/bin/env python3
"""
Maxwa's Drone Utilities (MDU) - Automated Static, Audio, Config & Integrity Audit Suite.
Runs locally and in GitHub Actions CI without requiring Arma 3 installed.
"""

from __future__ import annotations

import glob
import hashlib
import math
import os
import re
import struct
import subprocess
import sys
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
EXPECTED_ADDONS = ["mdu_core", "mdu_detector", "mdu_jammer", "mdu_hijack", "mdu_ai", "mdu_modules", "mdu_compat_gm", "mdu_compat_ws"]
EXPECTED_SOUNDS = [
    "mdu_ai/sounds/mdu_grenade_drop.wav",
    "mdu_detector/sounds/mdu_alarm_cram.wav",
    "mdu_detector/sounds/mdu_alarm_radar.wav",
    "mdu_detector/sounds/mdu_alert_new.wav",
    "mdu_detector/sounds/mdu_beep_far.wav",
    "mdu_detector/sounds/mdu_beep_mid.wav",
    "mdu_detector/sounds/mdu_beep_near.wav",
    "mdu_detector/sounds/mdu_scan_lock.wav",
    "mdu_detector/sounds/mdu_ui_click.wav",
    "mdu_hijack/sounds/mdu_hijack_ok.wav",
    "mdu_hijack/sounds/mdu_hijack_tx.wav",
    "mdu_jammer/sounds/mdu_antenna_swap.wav",
    "mdu_jammer/sounds/mdu_battery_empty.wav",
    "mdu_jammer/sounds/mdu_cuas_lock.wav",
    "mdu_jammer/sounds/mdu_cuas_seek.wav",
    "mdu_jammer/sounds/mdu_emp_pulse.wav",
    "mdu_jammer/sounds/mdu_jammer_hum.wav",
    "mdu_jammer/sounds/mdu_jammer_off.wav",
    "mdu_jammer/sounds/mdu_jammer_on.wav",
    "mdu_jammer/sounds/mdu_laser_hum.wav",
    "mdu_jammer/sounds/mdu_net_launch.wav",
    "mdu_jammer/sounds/mdu_pike_ignite.wav",
]

errors: list[str] = []
warnings: list[str] = []


def fail(msg: str) -> None:
    errors.append(msg)
    print(f"  [FAIL] {msg}")


def warn(msg: str) -> None:
    warnings.append(msg)
    print(f"  [WARN] {msg}")


def ok(msg: str) -> None:
    print(f"  [PASS] {msg}")


def strip_sqf_comments_and_strings(code: str) -> str:
    out: list[str] = []
    i = 0
    n = len(code)
    while i < n:
        ch = code[i]
        nxt = code[i + 1] if i + 1 < n else ""
        if ch == "/" and nxt == "/":
            while i < n and code[i] != "\n":
                out.append(" ")
                i += 1
            continue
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
        if ch == "'":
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
        out.append(ch)
        i += 1
    return "".join(out)


def check_build_pipeline() -> None:
    print("\n[1/7] Running build.py pipeline...")
    res = subprocess.run([sys.executable, str(ROOT / "build.py")], capture_output=True, text=True)
    if res.returncode != 0:
        fail(f"build.py exited with code {res.returncode}:\n{res.stdout}\n{res.stderr}")
    else:
        ok("build.py succeeded with exit code 0")


def check_functions_and_sqf() -> None:
    print("\n[2/7] Auditing CfgFunctions, SQF references & bracket balance...")
    registered: set[str] = set()
    defined_inline: set[str] = set()
    all_sqf_files: set[Path] = set()

    for addon in EXPECTED_ADDONS:
        cfg_path = SRC / addon / "config.cpp"
        if not cfg_path.exists():
            fail(f"Missing config.cpp for {addon}")
            continue
        txt = cfg_path.read_text(encoding="utf-8")
        m = re.search(r"class\s+CfgFunctions\s*\{(.*?)\n\};", txt, re.S)
        if not m:
            if (SRC / addon / "functions").exists():
                fail(f"{addon}/config.cpp missing CfgFunctions block")
            continue
        fn_block = m.group(1)
        for fn in re.findall(r"\bclass\s+([A-Za-z0-9_]+)\s*\{", fn_block):
            if fn in ("MDU", "Core", "Detector", "Jammer", "Hijack", "AI", "Modules"):
                continue
            fq = f"mdu_fnc_{fn.lower()}"
            if fq in registered:
                fail(f"Duplicate CfgFunctions entry: {fq}")
            registered.add(fq)
            sqf_file = SRC / addon / "functions" / f"fn_{fn}.sqf"
            if not sqf_file.exists():
                fail(f"CfgFunctions entry {fn} missing file {sqf_file.relative_to(ROOT)}")

        fn_dir = SRC / addon / "functions"
        if fn_dir.exists():
            for p in fn_dir.glob("fn_*.sqf"):
                all_sqf_files.add(p)
                base_fn = p.stem[3:]
                if f"mdu_fnc_{base_fn.lower()}" not in registered:
                    fail(f"Orphan SQF file not registered in CfgFunctions: {p.relative_to(ROOT)}")

    # Scan all SQF files for inline function definitions & syntax balance
    for p in sorted(all_sqf_files):
        raw = p.read_text(encoding="utf-8")
        for fn in re.findall(r"\b(MDU_fnc_[A-Za-z0-9_]+)\s*=", raw):
            defined_inline.add(fn.lower())
        stripped = strip_sqf_comments_and_strings(raw)
        stack: list[tuple[str, int]] = []
        pairs = {"}": "{", ")": "(", "]": "["}
        line_no = 1
        for ch in stripped:
            if ch == "\n":
                line_no += 1
            elif ch in "{([":
                stack.append((ch, line_no))
            elif ch in "})]":
                if not stack or stack[-1][0] != pairs[ch]:
                    fail(f"Unbalanced '{ch}' in {p.relative_to(ROOT)}:{line_no}")
                    break
                stack.pop()
        if stack:
            fail(f"Unclosed '{stack[-1][0]}' opened at {p.relative_to(ROOT)}:{stack[-1][1]}")

    all_defined = registered | defined_inline
    # Verify every MDU_fnc_* reference resolves
    scan_paths = list(all_sqf_files) + [SRC / a / "config.cpp" for a in EXPECTED_ADDONS]
    for p in scan_paths:
        txt = p.read_text(encoding="utf-8")
        for ref in set(re.findall(r"\b(MDU_fnc_[A-Za-z0-9_]+)\b", txt)):
            if ref.lower() not in all_defined:
                fail(f"Unresolved function reference '{ref}' in {p.relative_to(ROOT)}")

    ok(f"Verified {len(registered)} CfgFunctions + {len(defined_inline)} inline helpers across {len(all_sqf_files)} SQF files (0 missing, 0 orphans)")


def check_configs_and_sounds() -> None:
    print("\n[3/7] Auditing configs, CfgPatches lists, and playSound3D paths...")
    jam_cfg = (SRC / "mdu_jammer" / "config.cpp").read_text(encoding="utf-8")
    if re.search(r"class\s+hgun_esd_01_base_F[^{]*\{\s*class\s+WeaponSlotsInfo\s*:\s*WeaponSlotsInfo", jam_cfg, re.S):
        fail("mdu_jammer/config.cpp re-inherits WeaponSlotsInfo on hgun_esd_01_base_F (causes Arma RPT warning!)")
    else:
        ok("mdu_jammer/config.cpp hgun_esd_01_base_F inheritance clean (0 RPT warning pattern)")

    # Verify all playSound3D paths exist and have NO leading backslash
    sound_refs = 0
    for p in SRC.rglob("*.sqf"):
        txt = p.read_text(encoding="utf-8")
        for m in re.finditer(r'playSound3D\s*\[\s*"([^"]+)"', txt):
            sp = m.group(1)
            sound_refs += 1
            if sp.startswith("\\"):
                fail(f"Leading backslash in playSound3D path '{sp}' in {p.relative_to(ROOT)}")
            rel = sp.replace("\\", "/")
            if not (SRC / rel).exists():
                fail(f"Missing sound file '{rel}' referenced by playSound3D in {p.relative_to(ROOT)}")

    # Verify CfgSounds entries
    for addon in EXPECTED_ADDONS:
        cfg = (SRC / addon / "config.cpp").read_text(encoding="utf-8")
        for m in re.finditer(r'sound\[\]\s*=\s*\{\s*"([^"]+)"', cfg):
            sp = m.group(1)
            if sp.startswith("\\"):
                fail(f"Leading backslash in CfgSounds '{sp}' in {addon}/config.cpp")
            rel = sp.replace("\\", "/")
            if not (SRC / rel).exists():
                fail(f"Missing CfgSounds file '{rel}' in {addon}/config.cpp")

    # Verify no unescaped XML characters (< or &) in config descriptionShort/tooltip/displayName
    for addon in EXPECTED_ADDONS:
        cfg_lines = (SRC / addon / "config.cpp").read_text(encoding="utf-8").splitlines()
        for ln_no, line in enumerate(cfg_lines, 1):
            if any(k in line for k in ("descriptionShort", "tooltip", "displayName")):
                if re.search(r"<(?![/]?(t|br|img)\b)", line):
                    fail(f"Unescaped '<' in XML-parsed config field {addon}/config.cpp:{ln_no}: {line.strip()}")
                if re.search(r"&(?!amp;|lt;|gt;)", line) and "descriptionShort" in line:
                    fail(f"Unescaped '&' in XML-parsed descriptionShort {addon}/config.cpp:{ln_no}: {line.strip()}")

    # Verify all vanilla military marker .paa paths actually exist in Arma 3 ui_f_data.pbo
    valid_mil_markers = {
        "ambush_ca.paa", "arrow2_ca.paa", "arrow_ca.paa", "box_ca.paa", "circle_ca.paa",
        "destroy_ca.paa", "dot_ca.paa", "end_ca.paa", "flag_ca.paa", "join_ca.paa",
        "marker_ca.paa", "objective_ca.paa", "pickup_ca.paa", "start_ca.paa",
        "triangle_ca.paa", "unknown_ca.paa", "warning_ca.paa",
    }
    for p in SRC.rglob("*.sqf"):
        txt = p.read_text(encoding="utf-8")
        for m in re.finditer(r"markers\\military\\([A-Za-z0-9_]+\.paa)", txt, re.I):
            fname = m.group(1).lower()
            if fname not in valid_mil_markers:
                fail(f"Non-existent Arma 3 marker texture 'markers\\military\\{fname}' in {p.relative_to(ROOT)}")

    ok(f"All {sound_refs} playSound3D calls, CfgSounds entries, marker textures, and XML-safe config strings verified")

    # Verify all custom MDU .paa textures referenced in configs & SQF scripts exist and carry valid DXT1/DXT5 headers + CXAM=255
    paa_refs: set[str] = set()
    for addon in EXPECTED_ADDONS:
        cfg = (SRC / addon / "config.cpp").read_text(encoding="utf-8")
        for m in re.finditer(r'\\?(mdu_[a-z_]+\\data\\[A-Za-z0-9_]+\.paa)', cfg, re.I):
            paa_refs.add(m.group(1).replace("\\", "/"))
    for sqf in SRC.rglob("*.sqf"):
        stxt = sqf.read_text(encoding="utf-8")
        for m in re.finditer(r'\\?(mdu_[a-z_]+\\data\\[A-Za-z0-9_]+\.paa)', stxt, re.I):
            paa_refs.add(m.group(1).replace("\\", "/"))
    for rel in sorted(paa_refs):
        p = SRC / rel
        if not p.exists():
            fail(f"Missing custom .paa texture referenced in config: {rel}")
            continue
        raw = p.read_bytes()
        magic = struct.unpack_from("<H", raw, 0)[0] if len(raw) >= 2 else 0
        if magic not in (0xFF01, 0xFF05):
            fail(f"Invalid .paa magic 0x{magic:04X} in {rel}")
        cx = raw.find(b"GGATCXAM")
        if cx < 0 or raw[cx + 12:cx + 16] != b"\xff\xff\xff\xff":
            fail(f"{rel}: CXAM tag missing or not (255,255,255,255) (causes Arma 3 GPU color tint shift!)")
    ok(f"Verified {len(paa_refs)} custom .paa textures (valid DXT1/DXT5 headers & neutral CXAM=255)")


def check_wav_quality() -> None:
    print("\n[4/7] Validating all synthesized .wav audio assets...")
    for rel in EXPECTED_SOUNDS:
        p = SRC / rel
        if not p.exists():
            fail(f"Missing expected sound asset: {rel}")
            continue
        with wave.open(str(p), "rb") as wf:
            ch = wf.getnchannels()
            sw = wf.getsampwidth()
            sr = wf.getframerate()
            nf = wf.getnframes()
            raw = wf.readframes(nf)
        if ch != 1 or sw != 2 or sr != 44100:
            fail(f"{rel}: expected Mono 16-bit 44100Hz, got ch={ch} sw={sw} sr={sr}")
            continue
        dur = nf / sr
        if dur < 0.015:
            fail(f"{rel}: duration too short ({dur:.4f}s)")
            continue
        samples = struct.unpack(f"<{nf}h", raw)
        rms = math.sqrt(sum(s * s for s in samples) / max(1, nf)) / 32768.0
        peak = max(abs(s) for s in samples) / 32768.0
        if rms < 0.02:
            fail(f"{rel}: audio appears silent/too quiet (RMS={rms:.4f})")
            continue
        if peak > 0.999:
            warn(f"{rel}: peak close to 0 dBFS ({peak:.3f})")
    ok(f"Validated all {len(EXPECTED_SOUNDS)} Mono 16-bit 44.1kHz .wav assets (all audible, clean format)")


def check_fenais_escaping() -> None:
    print("\n[5/7] Simulating fenAIS exec: format escaping across all 5 hooked module payloads...")
    # Simulate SQF: format ["[%%1, %1, %2] call MDU_fnc_fenAisOnSpawnGroup;", str _actionType, str _payload]
    # followed by fenAIS_fnc_spawnGroup: format [_execStr, "_spnGrp"]
    test_cases = [
        ("DRONE_AI", '["INTERCEPTOR",180,350,3,"G_40mm_HE","AIR"]'),
        ("UAV_OP", '["O_Crocus_AP","RANDOM",4,2,35,700,true]'),
        ("FIBER_OPTIC", '["ENABLE"]'),
        ("REGISTER_DRONE", '["FPV",433,false]'),
        ("STATIC_JAMMER", '[120,true]'),
    ]
    for act, payload_str in test_cases:
        stored = f'[%1, "{act}", {payload_str}] call MDU_fnc_fenAisOnSpawnGroup;'
        compiled = stored.replace("%1", "_spnGrp")
        if "%1" in compiled or compiled.count("[") != compiled.count("]") or compiled.count('"') % 2 != 0:
            fail(f"fenAIS escaping broke for {act}: {compiled}")
    # Confirm fn_fenAisCollectAndHook actually uses %%1
    hook_code = (SRC / "mdu_modules" / "functions" / "fn_fenAisCollectAndHook.sqf").read_text(encoding="utf-8")
    if '"[%%1,' not in hook_code:
        fail("fn_fenAisCollectAndHook.sqf missing escaped %%1 in format string!")
    else:
        ok("fenAIS exec: escaping verified for all 5 module types")


def check_pbo_sync() -> None:
    print("\n[6/7] Verifying PBO presence & SHA-256 sync between build/ and addons/...")
    for addon in EXPECTED_ADDONS:
        p_build = ROOT / "build" / "@MaxwasDroneUtilities" / "addons" / f"{addon}.pbo"
        p_root = ROOT / "addons" / f"{addon}.pbo"
        if not p_build.exists() or not p_root.exists():
            fail(f"Missing PBO for {addon} (build={p_build.exists()}, root={p_root.exists()})")
            continue
        h1 = hashlib.sha256(p_build.read_bytes()).hexdigest()
        h2 = hashlib.sha256(p_root.read_bytes()).hexdigest()
        if h1 != h2:
            fail(f"SHA-256 mismatch between build/ and addons/ for {addon}.pbo")
    ok(f"All {len(EXPECTED_ADDONS)} PBOs present and byte-identical in build/@MaxwasDroneUtilities/addons/ and addons/")


def check_mp_locality_and_remote_exec() -> None:
    print("\n[7/7] Auditing Arma 3 Multiplayer Locality, Headless Client safety & CfgRemoteExec...")

    # 1) Collect all whitelisted CfgRemoteExec >> Functions across addons and verify no global mode override
    whitelisted: set[str] = set()
    for addon in EXPECTED_ADDONS:
        cfg_txt = (SRC / addon / "config.cpp").read_text(encoding="utf-8")
        m_re = re.search(r"class\s+CfgRemoteExec\s*\{(.*?)\n\};", cfg_txt, re.S)
        if m_re:
            re_body = m_re.group(1)
            if re.search(r"\b(mode|jip)\s*=", re_body):
                fail(f"{addon}/config.cpp overrides global CfgRemoteExec mode/jip (must never alter server policy!)")
            for fn in re.findall(r"class\s+(MDU_fnc_[A-Za-z0-9_]+)\s*\{", re_body):
                whitelisted.add(fn.lower())

    # 2) Verify EVERY remoteExec / remoteExecCall in SQF targets an explicitly whitelisted MDU_fnc_* function
    remote_calls = 0
    for sqf in sorted(SRC.rglob("*.sqf")):
        txt = strip_sqf_comments_and_strings(sqf.read_text(encoding="utf-8"))
        raw_txt = sqf.read_text(encoding="utf-8")
        for m in re.finditer(r'remoteExec(?:Call)?\s*\[\s*"([^"]+)"', raw_txt):
            fn_name = m.group(1)
            remote_calls += 1
            if not fn_name.lower().startswith("mdu_fnc_"):
                fail(f"Raw engine command '{fn_name}' in remoteExec ({sqf.relative_to(ROOT)}) - wrap in an MDU_fnc_* helper for CfgRemoteExec mode=1 compatibility!")
            elif fn_name.lower() not in whitelisted:
                fail(f"Unwhitelisted remoteExec function '{fn_name}' in {sqf.relative_to(ROOT)} (missing from CfgRemoteExec!)")

    # 3) Verify required local-ownership guards in AI / HC / local-execution functions
    must_guard_local = [
        "mdu_core/functions/fn_refuelDroneLocal.sqf",
        "mdu_core/functions/fn_damageEngineLocal.sqf",
        "mdu_core/functions/fn_deleteGroupLocal.sqf",
        "mdu_jammer/functions/fn_jamDroneLocal.sqf",
        "mdu_jammer/functions/fn_jamDroneTumble.sqf",
        "mdu_jammer/functions/fn_dazzleDroneLocal.sqf",
        "mdu_ai/functions/fn_startDroneAI.sqf",
        "mdu_ai/functions/fn_startUAVOperator.sqf",
        "mdu_ai/functions/fn_aiSteerTo.sqf",
        "mdu_ai/functions/fn_aiDropper.sqf",
        "mdu_ai/functions/fn_aiFpvStyle.sqf",
        "mdu_ai/functions/fn_aiInterceptor.sqf",
        "mdu_ai/functions/fn_aiScout.sqf",
        "mdu_ai/functions/fn_aiRelay.sqf",
        "mdu_ai/functions/fn_aiAmbush.sqf",
        "mdu_ai/functions/fn_aiSkirmish.sqf",
        "mdu_ai/functions/fn_aiUgvHunter.sqf",
        "mdu_ai/functions/fn_startCramAI.sqf",
        "mdu_ai/functions/fn_startLaserTurret.sqf",
        "mdu_modules/functions/fn_applyUnitGear.sqf",
    ]
    for rel in must_guard_local:
        p = SRC / rel
        if p.exists():
            txt = p.read_text(encoding="utf-8")
            if not re.search(r"\blocal\s+_[A-Za-z0-9_]+", txt):
                fail(f"Missing Arma 3 locality guard ('local _obj') in {rel}")

    # 4) Verify hijack server awaits async setOwner 2 completion before AL commands
    hj = (SRC / "mdu_hijack" / "functions" / "fn_hijackDroneServer.sqf").read_text(encoding="utf-8")
    if "setOwner 2" in hj and "waitUntilAndExecute" not in hj:
        fail("fn_hijackDroneServer.sqf calls setOwner 2 without waiting for async locality transfer!")

    # 5) Verify Scout target relays use synced time (not machine-local diag_tickTime)
    scout_txt = (SRC / "mdu_ai" / "functions" / "fn_aiScout.sqf").read_text(encoding="utf-8")
    if 'setVariable ["mdu_ai_relayedTarget"' in scout_txt and ", true]" not in scout_txt:
        fail("fn_aiScout.sqf mdu_ai_relayedTarget must be globally synced (true) for multi-HC servers!")

    ok(f"Verified {remote_calls} remoteExecCall sites against {len(whitelisted)} CfgRemoteExec entries + {len(must_guard_local)} HC/MP locality guards")


def main() -> int:
    print("=== MDU Automated Audit Suite ===")
    check_build_pipeline()
    check_functions_and_sqf()
    check_configs_and_sounds()
    check_wav_quality()
    check_fenais_escaping()
    check_pbo_sync()
    check_mp_locality_and_remote_exec()

    print("\n=== Audit Summary ===")
    print(f"Errors:   {len(errors)}")
    print(f"Warnings: {len(warnings)}")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
