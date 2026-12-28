#!/usr/bin/env python3
"""Generates resources/properties, settings and strings XML for Solstice, Meridian, and Atlas.

Usage:
    python3 tools/gen_face_settings.py              # all 3 new faces
    python3 tools/gen_face_settings.py solstice     # one face
"""
import os
import sys
from xml.sax.saxutils import escape

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

SOLSTICE_STATS = [
    "None", "Battery", "Steps", "Heart rate", "Calories", "Body battery", "Floors", "Distance"
]
MERIDIAN_CHIPS = [
    "None", "Heart rate", "Calories", "Body battery", "Floors", "Distance", "Temperature", "Notifications", "Stress"
]
ATLAS_CELLS = [
    "None", "Date", "Battery", "Steps", "Heart rate", "Calories", "Body battery",
    "Floors", "Distance", "Temperature", "Notifications", "Stress"
]

FACES = {
    "solstice": {
        "app_name": "Solstice",
        "settings": [
            ("Theme", "Palette", "list", 0, ["Solar", "Ice", "Mono"]),
            ("Accent", "Accent override", "list", 0, ["Theme default", "Gold", "Cyan", "Coral", "Mint", "White"]),
            ("BgColor", "Background", "list", 0, ["Black", "Charcoal", "Warm dark", "Night blue"]),
            ("ShowSeconds", "Seconds hand", "boolean", True, None),
            ("ShowDigital", "Digital time", "boolean", True, None),
            ("TimeFormat", "Time format", "list", 0, ["Watch setting", "12 hour", "24 hour"]),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 0, ["SUN 22 NOV", "22 NOV", "22.11"]),
            ("Foot1", "Footer stat 1", "list", 1, SOLSTICE_STATS),
            ("Foot2", "Footer stat 2", "list", 2, SOLSTICE_STATS),
            ("Foot3", "Footer stat 3", "list", 3, SOLSTICE_STATS),
            ("AodMode", "Always-on content", "list", 0, ["Hands + time", "Time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
    "meridian": {
        "app_name": "Meridian",
        "settings": [
            ("Theme", "Accent theme", "list", 0, ["Cyan", "Lime", "Amber", "Coral", "Azure", "Monochrome"]),
            ("BgColor", "Background", "list", 0, ["Black", "Slate", "Charcoal"]),
            ("AccentMinutes", "Accent color on minutes", "boolean", True, None),
            ("TimeFormat", "Time format", "list", 0, ["Watch setting", "12 hour", "24 hour"]),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 0, ["SUN 22 NOV", "22 NOV", "22 / 11"]),
            ("ShowChips", "Show bottom chips", "boolean", True, None),
            ("Chip1", "Bottom chip 1", "list", 2, MERIDIAN_CHIPS),
            ("Chip2", "Bottom chip 2", "list", 3, MERIDIAN_CHIPS),
            ("Chip3", "Bottom chip 3", "list", 7, MERIDIAN_CHIPS),
            ("HrMax", "Max heart rate", "number", 190, (120, 220)),
            ("AodContent", "Always-on content", "list", 0, ["Time + battery", "Time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
    "atlas": {
        "app_name": "Atlas",
        "settings": [
            ("Theme", "Color scheme", "list", 0, ["Tactical", "Amber", "Slate"]),
            ("BgColor", "Background", "list", 0, ["Black", "Carbon", "Warm dark"]),
            ("TimeFormat", "Time format", "list", 0, ["Watch setting", "12 hour", "24 hour"]),
            ("ShowSeconds", "Show seconds", "boolean", True, None),
            ("ShowBars", "Show cell meter bars", "boolean", True, None),
            ("TL", "Top-left cell", "list", 1, ATLAS_CELLS),
            ("TR", "Top-right cell", "list", 2, ATLAS_CELLS),
            ("BL", "Bottom-left cell", "list", 3, ATLAS_CELLS),
            ("BR", "Bottom-right cell", "list", 4, ATLAS_CELLS),
            ("AodContent", "Always-on content", "list", 0, ["Time + grid + battery", "Time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
}


def generate(name):
    spec = FACES[name]
    res_root = os.path.join(REPO, "faces", name, "resources")
    strings = {"AppName": spec["app_name"]}
    option_ids = {}
    props, sets = [], []

    def opt_id(text):
        if text not in option_ids:
            option_ids[text] = "Opt%d" % len(option_ids)
            strings[option_ids[text]] = text
        return option_ids[text]

    for sid, title, kind, default, opts in spec["settings"]:
        strings[sid] = title
        if kind == "list":
            props.append('<property id="%s" type="number">%d</property>' % (sid, default))
            entries = "".join(
                '<listEntry value="%d">@Strings.%s</listEntry>\n' % (i, opt_id(o))
                for i, o in enumerate(opts)
            )
            sets.append(
                '<setting propertyKey="@Properties.%s" title="@Strings.%s"><settingConfig type="list">\n%s</settingConfig></setting>'
                % (sid, sid, entries)
            )
        elif kind == "boolean":
            props.append('<property id="%s" type="boolean">%s</property>' % (sid, "true" if default else "false"))
            sets.append(
                '<setting propertyKey="@Properties.%s" title="@Strings.%s"><settingConfig type="boolean"/></setting>'
                % (sid, sid)
            )
        elif kind == "number":
            props.append('<property id="%s" type="number">%d</property>' % (sid, default))
            sets.append(
                '<setting propertyKey="@Properties.%s" title="@Strings.%s"><settingConfig type="numeric" min="%d" max="%d"/></setting>'
                % (sid, sid, opts[0], opts[1])
            )

    def write(rel, body):
        full = os.path.join(res_root, rel)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w", encoding="utf-8") as handle:
            handle.write(body)

    write("properties/properties.xml", "<properties>\n" + "\n".join(props) + "\n</properties>\n")
    write("settings/settings.xml", "<settings>\n" + "\n".join(sets) + "\n</settings>\n")
    write(
        "strings/strings.xml",
        "<strings>\n" + "".join('<string id="%s">%s</string>\n' % (k, escape(v)) for k, v in strings.items()) + "</strings>\n",
    )
    print("Generated %s: %d strings, %d settings" % (name, len(strings), len(spec["settings"])))


def main():
    targets = sys.argv[1:] if len(sys.argv) > 1 else list(FACES.keys())
    for name in targets:
        if name not in FACES:
            print("ERROR: unknown face '%s' (expected one of: %s)" % (name, ", ".join(FACES.keys())))
            return 1
        generate(name)
    return 0


if __name__ == "__main__":
    sys.exit(main())
