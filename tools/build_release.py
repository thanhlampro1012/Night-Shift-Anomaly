#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Công cụ 1-lệnh đồng bộ & phát hành cho Night Shift Anomaly:
  python tools/build_release.py
Thực hiện: rojo sourcemap -> rojo build (.rbxlx) -> đồng bộ .rbxmx -> selene src/ -> verify_project.py -> báo cáo Go LIVE.
"""
import os
import re
import shutil
import subprocess
import sys
import uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def build_env() -> dict:
    env = os.environ.copy()
    rokit_bin = os.path.join(os.path.expanduser("~"), ".rokit", "bin")
    if os.path.isdir(rokit_bin):
        env["PATH"] = rokit_bin + os.pathsep + env.get("PATH", "")
    return env


def run_step(cmd: list, env: dict) -> int:
    resolved_exe = shutil.which(cmd[0], path=env.get("PATH")) or cmd[0]
    actual_cmd = [resolved_exe] + cmd[1:]
    print(f"[RUN] {' '.join(cmd)}")
    proc = subprocess.run(actual_cmd, cwd=ROOT, env=env)
    return proc.returncode


def sync_rbxmx() -> None:
    folder_class = {
        "src/shared": ("Shared", "ModuleScript"),
        "src/server": ("Server", None),
        "src/client": ("Client", None),
    }
    src_map = {}
    src_meta = {}
    for folder_rel, (rbx_folder, fixed_cls) in folder_class.items():
        d = os.path.join(ROOT, folder_rel)
        for fn in sorted(os.listdir(d)):
            if not fn.endswith(".luau"):
                continue
            if fn.endswith(".server.luau"):
                name, cls = fn[: -len(".server.luau")], "Script"
            elif fn.endswith(".client.luau"):
                name, cls = fn[: -len(".client.luau")], "LocalScript"
            else:
                name, cls = fn[: -len(".luau")], fixed_cls or "ModuleScript"
            body = open(os.path.join(d, fn), encoding="utf-8").read().replace("\r\n", "\n")
            if "]]>" in body:
                raise RuntimeError(f"CDATA conflict in {fn}")
            src_map[name] = body
            src_meta[name] = (rbx_folder, cls)

    pkg_path = os.path.join(ROOT, "Night_Shift_Anomaly_Package.rbxmx")
    pkg_txt = open(pkg_path, encoding="utf-8").read()
    synced = set()
    pat = re.compile(
        r'(<Item class="(?:ModuleScript|Script|LocalScript)"[^>]*>\s*<Properties>\s*<string name="Name">)([^<]+)(</string>.*?<ProtectedString name="Source"><!\[CDATA\[).*?(\]\]></ProtectedString>)',
        re.S,
    )

    def repl_item(m):
        name = m.group(2)
        if name in src_map:
            synced.add(name)
            return m.group(1) + name + m.group(3) + src_map[name] + m.group(4)
        return m.group(0)

    new_pkg = pat.sub(repl_item, pkg_txt)
    missing = sorted(set(src_map) - synced)
    if missing:
        refs = [int(x) for x in re.findall(r'referent="RBX(\d+)"', new_pkg)]
        next_ref = (max(refs) + 1) if refs else 100
        for name in missing:
            rbx_folder, cls = src_meta[name]
            guid = "{" + str(uuid.uuid4()).upper() + "}"
            ref = f"RBX{next_ref:05d}"
            next_ref += 1
            item_xml = (
                f'\t\t\t<Item class="{cls}" referent="{ref}">\n'
                f"\t\t\t\t<Properties>\n"
                f'\t\t\t\t\t<string name="Name">{name}</string>\n'
                f'\t\t\t\t\t<string name="ScriptGuid">{guid}</string>\n'
                f'\t\t\t\t\t<ProtectedString name="Source"><![CDATA[{src_map[name]}]]></ProtectedString>\n'
                f"\t\t\t\t</Properties>\n"
                f"\t\t\t</Item>\n"
            )
            folder_pat = re.compile(
                rf'(<Item class="Folder"[^>]*>\s*<Properties>\s*<string name="Name">{re.escape(rbx_folder)}</string>\s*</Properties>\s*)',
                re.S,
            )
            m_folder = folder_pat.search(new_pkg)
            if not m_folder:
                raise RuntimeError(f"Folder '{rbx_folder}' not found in .rbxmx")
            pos = m_folder.end()
            new_pkg = new_pkg[:pos] + item_xml + new_pkg[pos:]
            synced.add(name)
            print(f"[SYNC INSERT] Added {cls} '{name}' into {rbx_folder}")

    open(pkg_path, "w", encoding="utf-8", newline="\n").write(new_pkg)
    print(f"[SYNC OK] {len(synced)}/{len(src_map)} scripts synced into Night_Shift_Anomaly_Package.rbxmx")


def print_live_readiness() -> None:
    mc = open(os.path.join(ROOT, "src/shared/MonetizationConfig.luau"), encoding="utf-8").read()
    gc = open(os.path.join(ROOT, "src/shared/GameConfig.luau"), encoding="utf-8").read()
    dm = open(os.path.join(ROOT, "src/server/DataManager.luau"), encoding="utf-8").read()

    dev_free = "DEV_FREE_TEST_IN_STUDIO = true" in mc
    ds_match = re.search(r'local DATASTORE_NAME = "([^"]+)"', dm)
    ds_name = ds_match.group(1) if ds_match else "unknown"
    mon_ids = re.findall(r"(\w+)\s*=\s*\{\s*Id\s*=\s*(\d+)", mc)
    badge_block = gc.split("GameConfig.BADGES = {")[1].split("} :: { [string]: BadgeSpec }")[0]
    badge_ids = re.findall(r'Key\s*=\s*"(\w+)"\s*,\s*Id\s*=\s*(\d+)', badge_block)

    mon_ready = sum(1 for _, v in mon_ids if int(v) > 0)
    badge_ready = sum(1 for _, v in badge_ids if int(v) > 0)
    print(
        f"[GO-LIVE STATUS] DEV_FREE_TEST_IN_STUDIO={dev_free} | DATASTORE='{ds_name}' | "
        f"MonetizationIDs={mon_ready}/{len(mon_ids)} | BadgeIDs={badge_ready}/{len(badge_ids)}"
    )


def main() -> int:
    env = build_env()
    if run_step(["rojo", "sourcemap", "default.project.json", "--output", "sourcemap.json"], env) != 0:
        return 1
    if run_step(["rojo", "build", "default.project.json", "-o", "Night_Shift_Anomaly_MVP.rbxlx"], env) != 0:
        return 1
    sync_rbxmx()
    if run_step(["selene", "src/"], env) != 0:
        return 1
    if run_step([sys.executable, "-X", "utf8", os.path.join("tools", "verify_project.py")], env) != 0:
        return 1
    print_live_readiness()
    return 0


if __name__ == "__main__":
    sys.exit(main())
