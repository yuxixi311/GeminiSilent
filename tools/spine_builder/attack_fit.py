"""Fit each standard guard across the whole clip, without a costume swap."""

from copy import deepcopy

from attack_family import _guard_handoff


def fit(rig, channel, signal):
    forearm = next(b for b in rig["bones"] if b["name"] == "arm_r_forearm")
    guard = rig["animations"]["idle_loop"]["slots"]
    # This generation of single-view animations used setup-pose clothes.
    # Keep their existing arm gestures and the original face and effects.
    for key, clip in rig["animations"].items():
        slots = clip.get("slots", {})
        chest = slots.get("torso_chest_bodice", {}).get("attachment", [])
        if not chest:
            for slot in (
                "torso_chest_bodice",
                "torso_waist_belt",
                "arm_r_upper",
                "neck",
            ):
                slots.setdefault(slot, {})["attachment"] = deepcopy(
                    guard[slot]["attachment"]
                )
            continue
        # Only arcs painted from the same angle as the idle stance. Keep
        # the bespoke side views for thrusts, light strike and deep lunges.
        throw = key in {
            "card_shiv",
            "card_brew_poisoned_stab",
            "card_dagger_throw",
            "card_pinpoint",
            "card_flechettes",
            "card_ricochet",
        }
        if not throw and not any(frame["name"] == "turn9_ready" for frame in chest):
            continue
        bones = clip["bones"]
        if (
            "translate" not in bones["arm_r_forearm"]
            and max(f["value"] for f in bones["arm_r_upper"]["rotate"]) > 48
        ):
            _guard_handoff(bones, forearm, channel, signal)
        for slot in ("torso_chest_bodice", "torso_waist_belt", "arm_r_upper"):
            keys = slots[slot]["attachment"]
            slots[slot]["attachment"] = keys[:1]
    _fit_cuffs(rig)
    _join_elbow(rig)


# Four upper-arm bends fold the standard weighted cuff back on itself.
ACTIONS = (
    "card_wear_tracking",
    "card_wear_blur",
    "card_wear_burst",
    "card_wear_accuracy",
)


def _fit_cuffs(rig):
    slot = "arm_r_forearm_sleeve"
    pieces = rig["skins"][0]["attachments"][slot]
    cuff = pieces["sleeve_palm"]
    if cuff["path"] != slot or any(
        cuff[k] != pieces[slot][k] for k in ("uvs", "triangles", "width", "height")
    ):
        raise ValueError(
            "Existing single-bone sleeve no longer matches the painted cuff"
        )
    for motion in ACTIONS:
        slots = rig["animations"][motion]["slots"]
        slots[slot] = {"attachment": [{"time": 0.0, "name": "sleeve_palm"}]}


def _join_elbow(rig):
    """Extend only the lining at the elbow. Keep the wrist end pinned."""
    slot = "arm_r_forearm_sleeve"
    source, fixed = "sleeve_palm", "turn22_elbow_palm"
    skin = next(x for x in rig["skins"] if x["name"] == "default")
    attachments = skin["attachments"][slot]
    mesh = deepcopy(attachments[source])
    mesh["path"] = mesh.get("path", source)
    points = mesh["vertices"]
    i = 0
    while i < len(points):
        n = points[i]
        i += 1
        for _ in range(n):
            bone, x, y, _weight = points[i : i + 4]
            if rig["bones"][bone]["name"] != "arm_r_forearm":
                raise ValueError("Unexpected forearm influence")
            # Smooth, monotonic patch on the elbow end. Keep the entire lower cuff fixed.
            u = min(1.0, max(0.0, (y + 32.0) / 48.0))
            v = min(1.0, max(0.0, (x + 40.0) / 36.0))
            gain = u * u * (3.0 - 2.0 * u) * v * v * (3.0 - 2.0 * v)
            points[i + 1] = round(x + 6.5 * gain, 6)
            points[i + 2] = round(y + 10.5 * gain, 6)
            i += 4
    attachments[fixed] = mesh
    for clip in ("card_brew_bouncing_flask", "card_brew_snakebite"):
        track = rig["animations"][clip]["slots"][slot]["attachment"]
        if not any(key["name"] in (source, fixed) for key in track):
            raise ValueError(clip + " has no palm sleeve")
        for key in track:
            if key["name"] == source:
                key["name"] = fixed
