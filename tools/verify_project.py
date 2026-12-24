#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Công cụ kiểm định toàn vẹn 13 lớp cho Game 06: Night Shift Anomaly
Chạy lệnh: python tools/verify_project.py
"""
import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def strip_comments_strings(code: str) -> str:
    out = re.sub(r"--\[\[.*?\]\]", " ", code, flags=re.S)
    out = re.sub(r"--[^\n]*", " ", out)
    out = re.sub(r"\[\[.*?\]\]", '""', out, flags=re.S)
    out = re.sub(r'"(?:\\.|[^"\\])*"', '""', out)
    out = re.sub(r"'(?:\\.|[^'\\])*'", "''", out)
    return out


def parse_kv(block: str) -> dict:
    return dict(re.findall(r'^\s*([A-Za-z0-9_]+)\s*=\s*"((?:\\.|[^"\\])*)"', block, re.M))


def script_name_from_file(fn: str) -> str:
    for suf in (".server.luau", ".client.luau", ".luau"):
        if fn.endswith(suf):
            return fn[: -len(suf)]
    return fn


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--release",
        action="store_true",
        help="Enforce LIVE release gate (all monetization Id > 0 and DEV_FREE_TEST_IN_STUDIO = false)",
    )
    args = parser.parse_args()

    errors = []

    # 1. JSON configs & QA checklist
    for rel in ["default.project.json", "sourcemap.json", ".luaurc", ".vscode/settings.json", ".vscode/tasks.json"]:
        p = os.path.join(ROOT, rel)
        if not os.path.exists(p):
            errors.append(f"Missing config file: {rel}")
        else:
            try:
                json.load(open(p, "r", encoding="utf-8"))
            except Exception as exc:
                errors.append(f"Invalid JSON in {rel}: {exc}")
    if not os.path.exists(os.path.join(ROOT, "QA_RELEASE_CHECKLIST.md")):
        errors.append("Missing QA_RELEASE_CHECKLIST.md")

    # Load all Luau source modules
    all_src = {}
    src_by_name = {}
    for folder_rel in ["src/shared", "src/server", "src/client"]:
        d = os.path.join(ROOT, folder_rel)
        for fn in sorted(os.listdir(d)):
            if not fn.endswith(".luau"):
                continue
            rel = f"{folder_rel}/{fn}"
            code = open(os.path.join(d, fn), "r", encoding="utf-8").read().replace("\r\n", "\n")
            all_src[rel] = code
            src_by_name[script_name_from_file(fn)] = code

    # 2. Luau strict header, brackets, Remote contract & block keyword balance
    remotes_code = all_src["src/shared/RemotesInit.luau"]
    declared_remotes = set(
        re.findall(r'"([A-Za-z0-9_]+)"', remotes_code.split("local REMOTE_NAMES")[1].split("}")[0])
    )
    expr_prefixes = {"=", "return", "(", ",", "{", "or", "and", "not", "+", "-", "*", "/", ".."}

    fired_remotes = set()
    listened_remotes = set()
    for rel, code in all_src.items():
        if not code.startswith("--!strict"):
            errors.append(f"{rel}: Missing --!strict header")
        cleaned = strip_comments_strings(code)
        pairs = {")": "(", "]": "[", "}": "{"}
        stack = []
        for ch in cleaned:
            if ch in "([{":
                stack.append(ch)
            elif ch in ")]}":
                if not stack or stack[-1] != pairs[ch]:
                    errors.append(f"{rel}: Unbalanced bracket {ch}")
                    break
                stack.pop()
        if stack:
            errors.append(f"{rel}: Unclosed brackets {stack}")

        toks = re.findall(r"[A-Za-z_][A-Za-z0-9_]*|::|==|~=|<=|>=|\.\.|[^\s]", cleaned)
        depth = 0
        prev = ";"
        for tok in toks:
            if prev in (".", ":"):
                prev = tok
                continue
            if tok == "function":
                depth += 1
            elif tok == "if" and prev not in expr_prefixes:
                depth += 1
            elif tok in ("do", "repeat"):
                depth += 1
            elif tok in ("end", "until"):
                depth -= 1
                if depth < 0:
                    errors.append(f"{rel}: Extra '{tok}'")
                    break
            prev = tok
        if depth != 0:
            errors.append(f"{rel}: Unbalanced Luau blocks (depth={depth})")

        for m in re.findall(r'GetEvent\("([A-Za-z0-9_]+)"\)', code):
            if m not in declared_remotes:
                errors.append(f"{rel}: Undeclared RemoteEvent '{m}'")
        for m in re.finditer(r'GetEvent\("([A-Za-z0-9_]+)"\)\s*:\s*Fire', code):
            fired_remotes.add(m.group(1))
        for m in re.finditer(r'GetEvent\("([A-Za-z0-9_]+)"\)\.On(?:Server|Client)Event', code):
            listened_remotes.add(m.group(1))
        for m in re.finditer(r'local\s+(\w+)\s*=\s*RemotesInit\.GetEvent\("([A-Za-z0-9_]+)"\)', code):
            if f"{m.group(1)}:Fire" in code:
                fired_remotes.add(m.group(2))
            if f"{m.group(1)}.On" in code:
                listened_remotes.add(m.group(2))

        # Deprecated Roblox globals & forbidden patterns check
        for idx, line in enumerate(code.splitlines(), 1):
            code_only = line.split("--")[0]
            if re.search(r"(?<!task\.)(?<!\.)(?<!:)\b(?:wait|spawn|delay)\s*\(", code_only):
                errors.append(f"{rel}:{idx}: Deprecated global wait/spawn/delay")
        if re.search(r":\s*any\b", cleaned):
            errors.append(f"{rel}: Forbidden `: any` type annotation found")
        if re.search(r":\s*AwardBadge\s*\(", cleaned):
            errors.append(f"{rel}: Deprecated BadgeService:AwardBadge() - use AwardBadgeAsync()")
        if re.search(r":\s*IsFriendsWith\s*\(", cleaned):
            errors.append(f"{rel}: Deprecated Player:IsFriendsWith() - use IsFriendsWithAsync()")
        if re.search(r":\s*SetAsync\s*\(", cleaned):
            errors.append(f"{rel}: Forbidden SetAsync() - use UpdateAsync()")

        # [Player] table cleanup & OnServerEvent cooldown check
        for pm in re.findall(r"local\s+([A-Za-z0-9_]+)\s*:\s*\{\s*\[Player\]", code):
            if f"{pm}[player] = nil" not in code and f"{pm}[plr] = nil" not in code and "ForceExitLocker" not in code:
                errors.append(f"{rel}: Uncleaned [Player] map '{pm}'")
        for m in re.finditer(r'GetEvent\("([A-Za-z0-9_]+)"\)\.OnServerEvent:Connect', code):
            if m.group(1) != "StudioQACommandRequest" and "os.clock()" not in code[m.end() : m.end() + 360]:
                errors.append(f"{rel}: OnServerEvent '{m.group(1)}' missing cooldown")

    if declared_remotes - fired_remotes:
        errors.append(f"Unfired RemoteEvents: {sorted(declared_remotes - fired_remotes)}")
    if declared_remotes - listened_remotes:
        errors.append(f"Unlistened RemoteEvents: {sorted(declared_remotes - listened_remotes)}")

    # 3. 40 Anomalies 1-to-1 parity & FocalPos inside zone bounds
    gc = all_src["src/shared/GameConfig.luau"]
    am = all_src["src/server/AnomalyManager.luau"]
    sb = all_src["src/server/StoreBuilder.luau"]
    zones = {}
    for m in re.finditer(
        r'Id\s*=\s*"([^"]+)".*?Center\s*=\s*Vector3\.new\(([^)]+)\).*?Size\s*=\s*Vector3\.new\(([^)]+)\)', gc, re.S
    ):
        zones[m.group(1)] = (
            [float(x) for x in m.group(2).split(",")],
            [float(x) for x in m.group(3).split(",")],
        )
    anom_block = gc.split("GameConfig.ANOMALIES = {")[1].split("} :: { AnomalySpec }")[0]
    anoms = re.findall(
        r'Id\s*=\s*"([^"]+)".*?ZoneId\s*=\s*"([^"]+)".*?TitleEN\s*=\s*"([^"]+)".*?FocalPos\s*=\s*Vector3\.new\(([^)]+)\)',
        anom_block,
        re.S,
    )
    am_ids = set(re.findall(r'anomalyId\s*==\s*"([^"]+)"', am))
    if {a[0] for a in anoms} != am_ids:
        errors.append(f"Anomaly handler mismatch: config={len(anoms)} vs handlers={len(am_ids)}")
    for aid, zid, title_en, fp_s in anoms:
        if not title_en.strip():
            errors.append(f"Anomaly {aid} missing TitleEN")
        fp = [float(x) for x in fp_s.split(",")]
        c, s = zones[zid]
        if abs(fp[0] - c[0]) > s[0] / 2 or abs(fp[2] - c[2]) > s[2] / 2:
            errors.append(f"Anomaly {aid} FocalPos {fp} outside zone {zid}")
    sb_names = set(re.findall(r'Name\s*=\s*"([^"]+)"', sb))
    sb_dyn = set(re.findall(r'Name\s*=\s*"([^"]+)"\s*\.\.', sb))
    for p_name in set(re.findall(r'props:FindFirstChild\("([^"]+)"\)', am)):
        if p_name not in sb_names:
            errors.append(f"AnomalyManager prop '{p_name}' missing in StoreBuilder")
    for p_dyn in set(re.findall(r'props:FindFirstChild\("([^"]+)"\s*\.\.', am)):
        if p_dyn not in sb_dyn:
            errors.append(f"AnomalyManager dynamic prop '{p_dyn}' missing in StoreBuilder")

    # 4. DataManager StaffProfile 1-to-1 persistence parity & durability guards
    dm = all_src["src/server/DataManager.luau"]
    for req_tok in ("SessionLock", "IsReady", "IsLoading", "UpdateAsync", "ProcessedReceipts", "BindToClose"):
        if req_tok not in dm:
            errors.append(f"DataManager.luau: Missing required durability guard '{req_tok}'")
    m_type = re.search(r"export type StaffProfile = \{(.*?)\n\}", dm, re.S)
    if m_type:
        fields = [m.group(1) for m in re.finditer(r"^\t([A-Za-z0-9_]+)\s*:", m_type.group(1), re.M)]
        def_block = dm.split("local function defaultProfile")[1].split("\nend")[0]
        load_block = dm.split("function DataManager.LoadPlayer")[1].split("\nend")[0]
        save_block = dm.split("function DataManager.SavePlayer")[1].split("\nend")[0]
        for f in fields:
            if f not in def_block or (f != "LoadedFromStore" and (f not in load_block or f not in save_block)):
                errors.append(f"DataManager StaffProfile.{f} missing in default/Load/Save")

    # 5. LocaleConfig VI/EN parity & format specifiers
    lc = all_src["src/shared/LocaleConfig.luau"]
    hud = all_src["src/client/ShiftHUD.client.luau"]
    str_vi = parse_kv(lc.split("local STRINGS")[1].split("vi = {")[1].split("\n\t},")[0])
    str_en = parse_kv(lc.split("local STRINGS")[1].split("en = {")[1].split("\n\t},")[0])
    if set(str_vi) != set(str_en):
        errors.append("LocaleConfig STRINGS VI/EN key mismatch")
    for k in set(str_vi) & set(str_en):
        if re.findall(r"%(?:%|[-+0-9.]*[sd])", str_vi[k]) != re.findall(r"%(?:%|[-+0-9.]*[sd])", str_en[k]):
            errors.append(f"LocaleConfig STRINGS.{k} format specifier mismatch")
    ban_sec = lc.split("local BANNER_TEMPLATES")[1]
    ban_vi = parse_kv(ban_sec.split("vi = {")[1].split("\n\t},")[0])
    ban_en = parse_kv(ban_sec.split("en = {")[1].split("\n\t},")[0])
    if set(ban_vi) != set(ban_en):
        errors.append("LocaleConfig BANNER_TEMPLATES VI/EN key mismatch")
    for k in set(ban_vi) & set(ban_en):
        if re.findall(r"%(?:%|[-+0-9.]*[sd])", ban_vi[k]) != re.findall(r"%(?:%|[-+0-9.]*[sd])", ban_en[k]):
            errors.append(f"LocaleConfig BANNER.{k} format specifier mismatch")
    for key in set(re.findall(r'\bL\("([A-Za-z0-9_]+)"\)', hud)):
        if key not in str_vi:
            errors.append(f"ShiftHUD uses unknown locale key '{key}'")
    handled_tokens = set(re.findall(r'==\s*"(@[a-z]+:)"', lc))
    expected_ban_argc = {k: len(re.findall(r"%(?!%)[-0-9.]*[sd]", v)) for k, v in ban_vi.items()}

    def extract_balanced_brace(text: str, open_idx: int) -> str:
        depth = 0
        in_str = False
        esc = False
        for idx in range(open_idx, len(text)):
            ch = text[idx]
            if in_str:
                if esc:
                    esc = False
                elif ch == "\\":
                    esc = True
                elif ch == '"':
                    in_str = False
            else:
                if ch == '"':
                    in_str = True
                elif ch == "{":
                    depth += 1
                elif ch == "}":
                    depth -= 1
                    if depth == 0:
                        return text[open_idx + 1 : idx]
        return ""

    def count_top_level_items(body: str) -> int:
        stripped = body.strip()
        if not stripped:
            return 0
        depth = 0
        in_str = False
        esc = False
        items = 1
        for ch in stripped:
            if in_str:
                if esc:
                    esc = False
                elif ch == "\\":
                    esc = True
                elif ch == '"':
                    in_str = False
            else:
                if ch == '"':
                    in_str = True
                elif ch in "({[":
                    depth += 1
                elif ch in ")}]":
                    depth -= 1
                elif ch == "," and depth == 0:
                    items += 1
        if stripped.endswith(","):
            items -= 1
        return items

    for rel, code in all_src.items():
        if rel == "src/shared/GameConfig.luau":
            continue
        for m in re.finditer(r'\{\s*Key\s*=\s*"([A-Za-z0-9_]+)"', code):
            bkey = m.group(1)
            if bkey not in ban_vi:
                errors.append(f"{rel}: Unknown banner key '{bkey}'")
            else:
                # Layer 13: Verify exact Args count matches BANNER_TEMPLATES %s/%d count
                m_args = re.search(r"Args\s*=\s*\{", code[m.end() : m.end() + 60])
                if m_args:
                    args_body = extract_balanced_brace(code, m.end() + m_args.end() - 1)
                    got_argc = count_top_level_items(args_body)
                    if got_argc != expected_ban_argc[bkey]:
                        errors.append(
                            f"{rel}: Banner '{bkey}' passes {got_argc} args, expected {expected_ban_argc[bkey]}"
                        )
        # Layer 13b: Verify all @token: prefixes emitted by server/client exist in LocaleConfig
        if rel != "src/shared/LocaleConfig.luau":
            for tok in re.findall(r'"(@[a-z]+:[^"]*)"', code):
                pref = tok.split(":")[0] + ":"
                if pref not in handled_tokens:
                    errors.append(f"{rel}: Unknown localization token prefix '{tok}'")
        # Layer 12: LIVE server modules must send structured { Key = ... } banners (zero raw hardcoded strings)
        if rel.startswith("src/server/") and rel != "src/server/StudioQAService.luau":
            for m in re.finditer(
                r'GetEvent\("ShiftAlertBanner"\)\s*:\s*Fire(?:Client|AllClients)\(([^;]{1,220})', code
            ):
                call_snippet = m.group(1)
                if "Key =" not in call_snippet and "Key=" not in call_snippet:
                    errors.append(f"{rel}: Unlocalized raw ShiftAlertBanner payload near {call_snippet[:60]!r}")

    # 6. StudioQAService LIVE hard-gate & Acyclic require() DAG
    qa = all_src["src/server/StudioQAService.luau"]
    if qa.find("not RunService:IsStudio()") < 0 or qa.find("not RunService:IsStudio()") > qa.find("OnServerEvent:Connect"):
        errors.append("StudioQAService missing IsStudio() gate before OnServerEvent:Connect")

    graph = {}
    for rel, code in all_src.items():
        mod_name = script_name_from_file(os.path.basename(rel))
        graph[mod_name] = re.findall(r'require\([^)]*WaitForChild\("([A-Za-z0-9_]+)"\)\)', code)
    color = {k: 0 for k in graph}

    def dfs(u: str, st: list) -> None:
        color[u] = 1
        for v in graph.get(u, []):
            if v not in color:
                errors.append(f"Unknown require target '{v}' from '{u}'")
            elif color[v] == 1:
                errors.append(f"Circular require detected: {' -> '.join(st + [v])}")
            elif color[v] == 0:
                dfs(v, st + [v])
        color[u] = 2

    for node in sorted(graph):
        if color[node] == 0:
            dfs(node, [node])

    # 7. .rbxlx & .rbxmx XML integrity AND 100% byte-for-byte source parity with src/
    xml_count = 0
    for fn in sorted(os.listdir(ROOT)):
        if fn.endswith((".rbxlx", ".rbxmx")):
            xml_count += 1
            try:
                tree = ET.parse(os.path.join(ROOT, fn))
                found_scripts = {}
                for item in tree.getroot().iter("Item"):
                    if item.attrib.get("class") not in ("Script", "LocalScript", "ModuleScript"):
                        continue
                    props = item.find("Properties")
                    if props is None:
                        continue
                    s_name, s_src = None, None
                    for child in props:
                        if child.attrib.get("name") == "Name":
                            s_name = child.text
                        elif child.attrib.get("name") == "Source":
                            s_src = (child.text or "").replace("\r\n", "\n")
                    if s_name and s_name in src_by_name:
                        found_scripts[s_name] = s_src
                missing_in_xml = sorted(set(src_by_name) - set(found_scripts))
                if missing_in_xml:
                    errors.append(f"{fn}: Missing scripts vs src/: {missing_in_xml}")
                for s_name, expected_src in src_by_name.items():
                    if s_name in found_scripts and found_scripts[s_name] != expected_src:
                        errors.append(f"{fn}: Script '{s_name}' source differs from src/")
            except Exception as exc:
                errors.append(f"Invalid Roblox XML in {fn}: {exc}")

    if errors:
        print("[VERIFY FAILED]")
        for err in errors:
            print(" -", err)
        return 1

    # 14. External Roblox toolchain (Selene, Rojo, luau-lsp)
    env = os.environ.copy()
    env["PATH"] = f"{Path.home() / '.rokit' / 'bin'}{os.pathsep}{env.get('PATH', '')}"

    selene = shutil.which("selene", path=env["PATH"])
    if selene:
        r = subprocess.run([selene, "src"], cwd=ROOT, env=env, capture_output=True, text=True, encoding="utf-8")
        if r.returncode != 0:
            print(f"[VERIFY FAILED] Selene:\n{r.stdout}\n{r.stderr}")
            return 1
        print("[PASS] Selene lint (0 errors, 0 warnings)")
    elif args.release:
        print("[VERIFY FAILED] RELEASE GATE BLOCKED: selene not found in PATH")
        return 1

    rojo = shutil.which("rojo", path=env["PATH"])
    if rojo:
        with tempfile.TemporaryDirectory() as tmp:
            out_rbxl = Path(tmp) / "check.rbxl"
            r = subprocess.run(
                [rojo, "build", "default.project.json", "-o", str(out_rbxl)],
                cwd=ROOT,
                env=env,
                capture_output=True,
                text=True,
                encoding="utf-8",
            )
            if r.returncode != 0 or not out_rbxl.exists():
                print(f"[VERIFY FAILED] Rojo build:\n{r.stdout}\n{r.stderr}")
                return 1
        print("[PASS] Rojo build verified")
    elif args.release:
        print("[VERIFY FAILED] RELEASE GATE BLOCKED: rojo not found in PATH")
        return 1

    lsp = env.get("LUAU_LSP_BIN")
    if not (lsp and Path(lsp).exists()):
        lsp = shutil.which("luau-lsp", path=env["PATH"])
    defs = env.get("LUAU_DEFS")
    if lsp and defs and Path(defs).exists():
        r = subprocess.run(
            [lsp, "analyze", "--platform=roblox", f"--definitions={defs}", "--sourcemap=sourcemap.json", "src"],
            cwd=ROOT,
            env=env,
            capture_output=True,
            text=True,
            encoding="utf-8",
        )
        out = (r.stdout or "") + (r.stderr or "")
        errs = [
            ln
            for ln in out.splitlines()
            if re.search(r"TypeError|SyntaxError|DeprecatedApi|UnknownGlobal|Sourcemap parsing failed", ln)
        ]
        if errs:
            print("[VERIFY FAILED] luau-lsp errors:\n" + "\n".join(errs[:40]))
            return 1
        print("[PASS] Extra: luau-lsp strict type check (0 errors, sourcemap synced)")
    elif args.release:
        print("[VERIFY FAILED] RELEASE GATE BLOCKED: luau-lsp/LUAU_DEFS not found")
        return 1
    else:
        print("[SKIP] Extra: luau-lsp (set LUAU_LSP_BIN & LUAU_DEFS)")

    lune = env.get("LUNE_BIN")
    if not (lune and Path(lune).exists()):
        lune = shutil.which("lune", path=env["PATH"])
    tests_entry = Path(ROOT) / "tests" / "run.luau"
    if lune and tests_entry.exists():
        r = subprocess.run([lune, "run", "tests/run.luau"], cwd=ROOT, env=env, capture_output=True, text=True, encoding="utf-8")
        if r.returncode != 0:
            print(f"[VERIFY FAILED] Lune layout tests:\n{r.stdout}\n{r.stderr}")
            return 1
        print(f"[PASS] Extra: {(r.stdout or '').strip()}")
    elif args.release:
        print("[VERIFY FAILED] RELEASE GATE BLOCKED: lune not found")
        return 1
    else:
        print("[SKIP] Extra: lune (set LUNE_BIN)")

    # 15. Release readiness & --release gate
    mon_code = strip_comments_strings(all_src["src/shared/MonetizationConfig.luau"])
    zero_ids = len(re.findall(r"\bId\s*=\s*0\b", mon_code))
    studio_free = bool(re.search(r"DEV_FREE_TEST_IN_STUDIO\s*=\s*true\b", mon_code))
    gc_code = strip_comments_strings(all_src["src/shared/GameConfig.luau"])
    place_zero = bool(re.search(r"SHIFT_PLACE_ID\s*=\s*0\b", gc_code))
    badge_zero = (
        len(re.findall(r"\bId\s*=\s*0\b", gc_code.split("GameConfig.BADGES", 1)[1].split("\n}", 1)[0]))
        if "GameConfig.BADGES" in gc_code
        else 0
    )

    if args.release:
        rel_errs = []
        if zero_ids > 0:
            rel_errs.append(f"{zero_ids} monetization Id entries are still 0 in MonetizationConfig.luau")
        if studio_free:
            rel_errs.append("DEV_FREE_TEST_IN_STUDIO must be false for LIVE publish")
        if rel_errs:
            for re_msg in rel_errs:
                print(f"[FAIL] RELEASE GATE BLOCKED: {re_msg}")
            return 1
        print(f"[PASS] LIVE Release Gate verified (SHIFT_PLACE_ID=0? {place_zero}, unset badges={badge_zero})")
    else:
        print(
            f"[INFO] Release readiness: {zero_ids} unset monetization Ids, {badge_zero} unset badges, "
            f"SHIFT_PLACE_ID_zero={place_zero}, DEV_FREE_TEST_IN_STUDIO={studio_free}"
        )

    print(
        f"[VERIFY PASSED] {len(all_src)} Luau strict modules, {len(anoms)} Anomalies, "
        f"{len(declared_remotes)} RemoteEvents, {xml_count} Roblox XML packages (100% source parity) OK!"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
