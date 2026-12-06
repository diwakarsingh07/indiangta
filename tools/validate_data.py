#!/usr/bin/env python3
"""Validate every authored data file in this repo.

Engine-independent on purpose: CI (and any agent workspace without a Godot
binary) can gate a pull request on data correctness. Rules come from
docs/MISSION_SCHEMA.md.

Exit codes: 0 = pass, 1 = errors. Warnings only fail with --strict.
"""
from __future__ import annotations

import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

DISTRICTS = {
    "connaught_place",
    "chandni_chowk",
    "karol_bagh",
    "ito_ring_road",
    "dhaula_kuan",
    "yamuna_okhla",
}

STEP_TYPES = {
    "goto", "deliver", "follow", "protect", "destroy", "steal_vehicle",
    "reach_vehicle", "survive_timer", "kill_target", "escape_wanted",
    "dialogue", "cutscene",
}

STEP_PARAMS = {
    "goto": {"marker_radius_m"},
    "deliver": {"drop_id", "marker_radius_m"},
    "follow": {"distance_min_m", "distance_max_m", "fail_after_s"},
    "protect": {"target_ref", "health"},
    "destroy": {"target_ref", "count"},
    "steal_vehicle": {"vehicle_class"},
    "reach_vehicle": {"target_ref"},
    "survive_timer": {"seconds"},
    "kill_target": {"target_ref"},
    "escape_wanted": {"stars_clear"},
    "dialogue": {"lines"},
    "cutscene": {"cutscene_id"},
}

FAIL_TYPES = {
    "player_death", "time_limit", "distance", "wanted_level",
    "target_death", "vehicle_destroyed", "abandoned_vehicle",
}

SPAWN_KINDS = {"vehicle", "ped", "prop", "waypoint"}

TEMPLATES = {
    "courier", "chase", "escape", "protect", "steal", "race", "hit", "rescue",
}

HEX = re.compile(r"^#[0-9a-fA-F]{6}$")
ID_PATTERN = re.compile(r"^[a-z0-9_]{3,48}$")

errors: list[str] = []
warnings: list[str] = []


def error(msg: str) -> None:
    errors.append(msg)


def warn(msg: str) -> None:
    warnings.append(msg)


def load_json(path: pathlib.Path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        error(f"{path.relative_to(ROOT)}: invalid JSON — {exc}")
        return None


def check_contacts() -> set[str]:
    path = DATA / "contacts.json"
    if not path.exists():
        warn("data/contacts.json is missing; contact references cannot be checked")
        return set()
    data = load_json(path)
    if not isinstance(data, dict):
        return set()
    ids: set[str] = set()
    for entry in data.get("contacts", []):
        cid = entry.get("id")
        if not cid:
            error("data/contacts.json: contact without id")
            continue
        if cid in ids:
            error(f"data/contacts.json: duplicate contact id '{cid}'")
        ids.add(cid)
        if not entry.get("name"):
            warn(f"data/contacts.json: contact '{cid}' has no name")
    return ids


def check_characters() -> None:
    directory = DATA / "characters"
    if not directory.exists():
        error("data/characters/ is missing")
        return
    seen: set[str] = set()
    for path in sorted(directory.glob("*.json")):
        data = load_json(path)
        if not isinstance(data, dict):
            continue
        cid = data.get("id")
        if not cid or not ID_PATTERN.match(str(cid)):
            error(f"{path.name}: bad or missing id")
            continue
        if cid != path.stem:
            error(f"{path.name}: id '{cid}' must match the filename")
        if cid in seen:
            error(f"{path.name}: duplicate character id '{cid}'")
        seen.add(cid)
        if not data.get("display_name"):
            error(f"{path.name}: display_name is required")
        body = data.get("body", {})
        for key in ("height_m", "shoulder_m", "chest_m", "waist_m", "hip_m",
                    "arm_m", "thigh_m"):
            value = body.get(key)
            if not isinstance(value, (int, float)) or value <= 0:
                error(f"{path.name}: body.{key} must be a positive number")
        if isinstance(body.get("height_m"), (int, float)) and not 1.4 <= body["height_m"] <= 2.1:
            error(f"{path.name}: body.height_m outside 1.4–2.1 m")
        for key, value in (data.get("look") or {}).items():
            if isinstance(value, str) and key not in (
                "headgear", "carry", "top", "bottom", "footwear"
            ):
                if not HEX.match(value):
                    error(f"{path.name}: look.{key} is not a #rrggbb colour")
    # cross-check relationship partners
    for path in sorted(directory.glob("*.json")):
        data = load_json(path)
        if not isinstance(data, dict):
            continue
        partner = (data.get("relationship") or {}).get("partner")
        if partner and partner not in seen:
            error(f"{path.name}: relationship.partner '{partner}' has no character file")


def check_missions(contacts: set[str]) -> None:
    directory = DATA / "missions"
    if not directory.exists():
        warn("data/missions/ is missing; no missions to validate")
        return
    seen: set[str] = set()
    for path in sorted(directory.glob("*.json")):
        if path.name == "schema.json":
            continue
        check_mission(path, contacts, seen)


def check_mission(path: pathlib.Path, contacts: set[str], seen: set[str]) -> None:
    tag = path.name
    data = load_json(path)
    if not isinstance(data, dict):
        return

    mid = data.get("id")
    if not mid or not ID_PATTERN.match(str(mid)):
        error(f"{tag}: bad or missing id")
        return
    if mid != path.stem:
        error(f"{tag}: id '{mid}' must match the filename")
    if mid in seen:
        error(f"{tag}: duplicate mission id '{mid}'")
    seen.add(mid)

    for key in ("title", "giver_contact", "district", "trigger", "steps",
                "spawn_table", "fail_conditions", "reward_cash", "is_story"):
        if key not in data:
            error(f"{tag}: missing required field '{key}'")
    if data.get("giver_contact") not in contacts:
        error(f"{tag}: giver_contact '{data.get('giver_contact')}' not in data/contacts.json")
    if data.get("district") not in DISTRICTS:
        error(f"{tag}: district '{data.get('district')}' is not one of the six")

    trigger = data.get("trigger") or {}
    if trigger.get("type") not in {"radius", "object", "time", "contact_call"}:
        error(f"{tag}: trigger.type '{trigger.get('type')}' is invalid")

    steps = data.get("steps") or []
    if not steps:
        error(f"{tag}: at least one step is required")
    if len(steps) > 12:
        error(f"{tag}: {len(steps)} steps exceeds the 12-step limit")

    spawn_refs = set()
    for entry in data.get("spawn_table") or []:
        ref = entry.get("ref")
        if not ref:
            error(f"{tag}: spawn_table entry without ref")
            continue
        if ref in spawn_refs:
            error(f"{tag}: duplicate spawn ref '{ref}'")
        spawn_refs.add(ref)
        if entry.get("kind") not in SPAWN_KINDS:
            error(f"{tag}: spawn '{ref}' has invalid kind '{entry.get('kind')}'")
        at = entry.get("at")
        if not (isinstance(at, list) and len(at) == 3):
            error(f"{tag}: spawn '{ref}' needs at: [x, y, z]")

    step_ids = set()
    for step in steps:
        sid = step.get("id")
        if not sid:
            error(f"{tag}: step without id")
            continue
        if sid in step_ids:
            error(f"{tag}: duplicate step id '{sid}'")
        step_ids.add(sid)
        stype = step.get("type")
        if stype not in STEP_TYPES:
            error(f"{tag}/{sid}: step type '{stype}' is not in the schema")
            continue
        params = step.get("params")
        if not isinstance(params, dict):
            error(f"{tag}/{sid}: params must be an object")
            params = {}
        missing = STEP_PARAMS[stype] - set(params)
        if missing:
            error(f"{tag}/{sid}: {stype} is missing params {sorted(missing)}")
        if "target_ref" not in step:
            error(f"{tag}/{sid}: target_ref is required (may be null)")

    # second pass: references need the full step id set
    for step in steps:
        sid = step.get("id")
        target = step.get("target_ref")
        if target is not None and target not in spawn_refs:
            error(f"{tag}/{sid}: target_ref '{target}' is not a spawn_table ref")
        on_complete = step.get("on_complete")
        if on_complete is not None and on_complete not in step_ids:
            error(f"{tag}/{sid}: on_complete '{on_complete}' is not a step id")
        on_fail = step.get("on_fail")
        if on_fail is not None and on_fail != "@fail" and on_fail not in step_ids:
            error(f"{tag}/{sid}: on_fail '{on_fail}' is not a step id or '@fail'")

    for entry in data.get("fail_conditions") or []:
        if entry.get("type") not in FAIL_TYPES:
            error(f"{tag}: fail condition '{entry.get('type')}' is invalid")
        target = entry.get("target_ref")
        if target and target not in spawn_refs:
            error(f"{tag}: fail condition target_ref '{target}' is not a spawn_table ref")

    reward = data.get("reward_cash")
    if not isinstance(reward, int):
        error(f"{tag}: reward_cash must be an integer")
    elif data.get("is_story"):
        if not 2000 <= reward <= 15000:
            error(f"{tag}: story reward {reward} outside 2000–15000")
    elif not 400 <= reward <= 3000:
        error(f"{tag}: template reward {reward} outside 400–3000")

    template = data.get("template")
    if template is not None:
        if template not in TEMPLATES:
            error(f"{tag}: template '{template}' is not a known template")
        if data.get("is_story"):
            error(f"{tag}: a template mission cannot be is_story")
    if data.get("is_story") and not isinstance(data.get("act"), int):
        error(f"{tag}: story missions need act 1–3")


def check_manifest() -> None:
    path = ROOT / "project.godot"
    if not path.exists():
        error("project.godot is missing")
        return
    text = path.read_text(encoding="utf-8")
    match = re.search(r'run/main_scene="res://([^"]+)"', text)
    if not match:
        error("project.godot: no main scene")
    elif not (ROOT / match.group(1)).exists():
        error(f"project.godot: main scene {match.group(1)} does not exist")
    for autoload in re.findall(r'^([A-Za-z_][A-Za-z0-9_]*)="\*res://([^"]+)"', text, re.M):
        if not (ROOT / autoload[1]).exists():
            error(f"project.godot: autoload {autoload[0]} points at missing {autoload[1]}")


def main() -> int:
    strict = "--strict" in sys.argv
    contacts = check_contacts()
    check_characters()
    check_missions(contacts)
    check_manifest()

    for msg in warnings:
        print(f"warning: {msg}")
    for msg in errors:
        print(f"error: {msg}")

    print(f"\n{len(errors)} error(s), {len(warnings)} warning(s)")
    if errors or (strict and warnings):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
