#!/usr/bin/env python3
"""Generates resources/properties, settings and strings XML for all faces in faces/.

The 13 Vesper Collection faces are specified inline in FACES below. The Premium
Collection faces (Onyx, Prisma, Terranova, Velocita) keep their spec in
tools/face_specs/<slug>.json with the same shape:

    {"app_name": "Onyx",
     "extra_strings": {"StyleId": "Label", ...},
     "settings": [["Key", "Title", "list"|"boolean"|"number", default, options|null|[min, max]], ...]}

Usage:
    python3 tools/gen_face_settings.py              # all 17 faces in faces/
    python3 tools/gen_face_settings.py onyx         # one face
"""
import json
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
COLLECTION_FIELDS = [
    "None", "Battery", "Steps", "Heart rate", "Calories", "Active minutes",
    "Body battery", "Floors", "Distance", "Temperature", "Notifications",
    "Stress", "Altitude"
]
RING_FIELDS = [
    "Steps", "Battery", "Calories", "Active minutes", "Body battery", "Floors", "Distance"
]
TIME_FMTS = ["Watch setting", "12 hour", "24 hour"]
DATE_FMTS = ["SUN 22 NOV", "22 NOV", "22.11"]
TZ_OFFSETS = [
    "UTC-12", "UTC-11", "UTC-10", "UTC-9", "UTC-8", "UTC-7", "UTC-6", "UTC-5",
    "UTC-4", "UTC-3", "UTC-2", "UTC-1", "UTC+0", "UTC+1", "UTC+2", "UTC+3",
    "UTC+4", "UTC+5", "UTC+5:30", "UTC+6", "UTC+7", "UTC+8", "UTC+9", "UTC+10",
    "UTC+11", "UTC+12"
]
TZ_LABELS = ["UTC", "NYC", "LON", "AMS", "DXB", "TYO", "SYD", "SFO", "SIN", "HKG", "DEL", "HOME"]

FACES = {
    "solstice": {
        "app_name": "Solstice",
        "settings": [
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
            ("Theme", "Palette", "list", 0, ["Solar", "Ice", "Mono"]),
            ("Accent", "Accent override", "list", 0, ["Theme default", "Gold", "Cyan", "Coral", "Mint", "White"]),
            ("BgColor", "Background", "list", 0, ["Black", "Charcoal", "Warm dark", "Night blue"]),
            ("ShowSeconds", "Seconds hand", "boolean", True, None),
            ("ShowDigital", "Digital time (Analog mode)", "boolean", True, None),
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
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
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
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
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
    "aurora": {
        "app_name": "Aurora",
        "settings": [
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
            ("Theme", "Theme", "list", 0, ["Boreal Emerald", "Polar Violet", "Arctic Rose", "Solar Ice"]),
            ("TimeFormat", "Time format", "list", 0, TIME_FMTS),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 0, DATE_FMTS),
            ("ShowParticles", "Drifting aurora shimmer", "boolean", True, None),
            ("GoalMetric", "Horizon bar metric", "list", 0, RING_FIELDS),
            ("BottomField", "Secondary data field", "list", 3, COLLECTION_FIELDS),
            ("AodContent", "Always-on content", "list", 0, ["Time + horizon", "Time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
    "pulse": {
        "app_name": "Pulse",
        "settings": [
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
            ("Theme", "Theme", "list", 0, ["Biometric Green", "Cardiac Coral", "Clinical Cyan", "Amber Lab"]),
            ("TimeFormat", "Time format", "list", 0, TIME_FMTS),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 0, DATE_FMTS),
            ("StepGoal", "Daily step goal override (0=watch)", "number", 0, (0, 50000)),
            ("CalGoal", "Daily calorie goal", "number", 2400, (1000, 8000)),
            ("HrMax", "Max heart rate", "number", 190, (120, 220)),
            ("AodContent", "Always-on content", "list", 0, ["Time + heart rate", "Time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
    "tempo": {
        "app_name": "Tempo",
        "settings": [
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
            ("Theme", "Theme", "list", 0, ["Volt Yellow", "Track Orange", "Racing Cyan", "Scuderia Red"]),
            ("TimeFormat", "Time format", "list", 0, TIME_FMTS),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 0, DATE_FMTS),
            ("Field1", "Left telemetry field", "list", 8, COLLECTION_FIELDS),
            ("Field2", "Right telemetry field", "list", 5, COLLECTION_FIELDS),
            ("CalGoal", "Daily calorie goal", "number", 2400, (1000, 8000)),
            ("HrMax", "Max heart rate", "number", 190, (120, 220)),
            ("AodContent", "Always-on content", "list", 0, ["Time + HR + battery", "Time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
    "chrono": {
        "app_name": "Chrono",
        "settings": [
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
            ("Theme", "Theme", "list", 0, ["Champagne Enamel", "Racing Green", "Midnight Rose", "Silver Panda"]),
            ("TimeFormat", "Time format", "list", 0, TIME_FMTS),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 1, DATE_FMTS),
            ("ShowTicks", "Railway minute track", "boolean", True, None),
            ("SubLeft", "Left subdial", "list", 0, ["Small seconds", "Heart rate", "Battery", "Steps"]),
            ("SubBottom", "Bottom subdial", "list", 0, ["Day of week", "Body battery", "Steps goal"]),
            ("AodContent", "Always-on content", "list", 0, ["Hands + markers", "Hands only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
    "duo": {
        "app_name": "Duo",
        "settings": [
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
            ("Theme", "Theme", "list", 0, ["Terminal Amber", "Eurostar Cyan", "Aviation Gold", "Boarding Paper"]),
            ("TimeFormat", "Time format", "list", 0, TIME_FMTS),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 0, DATE_FMTS),
            ("TzOffset", "Second timezone offset", "list", 12, TZ_OFFSETS),
            ("TzLabel", "Second timezone label", "list", 0, TZ_LABELS),
            ("BottomField", "Boarding metric field", "list", 1, COLLECTION_FIELDS),
            ("AodContent", "Always-on content", "list", 0, ["Local + dual time", "Local time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
    "vantage": {
        "app_name": "Vantage",
        "settings": [
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
            ("Theme", "Theme", "list", 0, ["Olive Field", "Coyote Sand", "Cockpit Amber", "Night Ops Red"]),
            ("TimeFormat", "Time format", "list", 0, TIME_FMTS),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 0, DATE_FMTS),
            ("ShowCompass", "HUD heading tape", "boolean", True, None),
            ("Field1", "Left tactical bay", "list", 12, COLLECTION_FIELDS),
            ("Field2", "Right tactical bay", "list", 9, COLLECTION_FIELDS),
            ("AodContent", "Always-on content", "list", 0, ["Time + reticle + bat", "Time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
    "tide": {
        "app_name": "Tide",
        "settings": [
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
            ("Theme", "Theme", "list", 0, ["Nordic Sea", "Pacific Daylight", "Golden Cove", "Storm Slate"]),
            ("TimeFormat", "Time format", "list", 0, TIME_FMTS),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 0, DATE_FMTS),
            ("CurveSource", "Swell curve data", "list", 0, ["Temperature trend", "Elevation profile"]),
            ("Field1", "Left coastal field", "list", 2, COLLECTION_FIELDS),
            ("Field2", "Right coastal field", "list", 1, COLLECTION_FIELDS),
            ("AodContent", "Always-on content", "list", 0, ["Time + temp", "Time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
    "luna": {
        "app_name": "Luna",
        "settings": [
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
            ("Theme", "Theme", "list", 0, ["Royal Brass", "Obsidian Silver", "Rose Nebula", "Midnight Emerald"]),
            ("TimeFormat", "Time format", "list", 0, TIME_FMTS),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 1, DATE_FMTS),
            ("ShowStars", "Constellations & stars", "boolean", True, None),
            ("Field1", "Left data field", "list", 6, COLLECTION_FIELDS),
            ("Field2", "Right data field", "list", 3, COLLECTION_FIELDS),
            ("AodContent", "Always-on content", "list", 0, ["Time + moon", "Time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
    "ember": {
        "app_name": "Ember",
        "settings": [
            ("DialStyle", "Dial style", "list", 0, ["Analog", "Digital"]),
            ("Theme", "Theme", "list", 0, ["Ember VFD", "Classic Sage LCD", "Amber Illuminator", "Indiglo Teal"]),
            ("TimeFormat", "Time format", "list", 0, TIME_FMTS),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 0, DATE_FMTS),
            ("ShowGhost", "Unlit ghost LCD segments", "boolean", True, None),
            ("Field1", "Left LCD panel field", "list", 2, COLLECTION_FIELDS),
            ("Field2", "Right LCD panel field", "list", 3, COLLECTION_FIELDS),
            ("AodContent", "Always-on content", "list", 0, ["Time + weekday", "Time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
    "mosaic": {
        "app_name": "Mosaic",
        "extra_strings": {
            "StyleStudio": "Studio Hybrid",
            "StyleGrid": "Grid Digital",
            "StyleChrono": "Chrono Analog",
            "StyleMinimal": "Minimal Editorial",
            "StyleBlackStudio": "AMOLED Black Studio",
            "StyleBlackGrid": "AMOLED Black Grid",
            "StyleBlackChrono": "AMOLED Black Chrono",
            "ColTeal": "Luminous Teal",
            "ColAqua": "Electric Aqua",
            "ColSky": "Sky Azure",
            "ColCobalt": "Cobalt Blue",
            "ColViolet": "Royal Violet",
            "ColAmethyst": "Amethyst",
            "ColMagenta": "Neon Magenta",
            "ColRose": "Rose Quartz",
            "ColCoral": "Crimson Coral",
            "ColEmber": "Ember Orange",
            "ColAmber": "Warm Amber",
            "ColGold": "Solar Gold",
            "ColLime": "Volt Lime",
            "ColEmerald": "Emerald Mint",
            "ColJade": "Jade Mist",
            "ColIce": "Arctic Ice",
            "ColBronze": "Brushed Bronze",
            "ColMono": "Titanium Mono",
            "DataFrost": "Frost White",
            "DataWhite": "Pure White",
            "DataMint": "Glacier Mint",
            "DataIce": "Ice Blue",
            "DataSand": "Warm Sand",
            "DataAmber": "Soft Amber",
            "DataCoral": "Blush Coral",
            "DataLilac": "Soft Lilac",
            "DataSilver": "Brushed Silver",
            "DataGrey": "Slate Grey",
            "DataVolt": "Pale Volt",
            "DataMono": "Titanium Mono",
        },
        "settings": [
            ("ColorTheme", "Color palette preset", "list", 0, [
                "On-watch colors", "Aurora Teal", "Solar Gold", "Royal Violet",
                "Arctic Ice", "Ember Coral", "Emerald Volt", "Titanium Mono",
                "Pure AMOLED Black"
            ]),
            ("DialDetail", "Dial finish detail", "list", 0, ["Architectural", "Clean"]),
            ("TimeFormat", "Time format", "list", 0, TIME_FMTS),
            ("ShowSeconds", "Show seconds", "boolean", True, None),
            ("ShowDate", "Show date", "boolean", True, None),
            ("DateFormat", "Date format", "list", 0, DATE_FMTS),
            ("TileFrames", "Show tile frames & bars", "boolean", True, None),
            ("AmbientGlow", "AMOLED ambient glow", "boolean", True, None),
            ("CalGoal", "Daily calorie goal", "number", 2400, (1000, 8000)),
            ("HrMax", "Max heart rate", "number", 190, (120, 220)),
            ("AodContent", "Always-on content", "list", 0, ["Style match + battery", "Minimal time only"]),
            ("BurnInShift", "Shift always-on screen", "boolean", True, None),
        ],
    },
}


SPEC_DIR = os.path.join(REPO, "tools", "face_specs")


def load_json_specs():
    """Loads tools/face_specs/<slug>.json into FACES (inline specs win on name clashes)."""
    if not os.path.isdir(SPEC_DIR):
        return
    for entry in sorted(os.listdir(SPEC_DIR)):
        if not entry.endswith(".json"):
            continue
        slug = entry[:-5]
        if slug in FACES:
            continue
        with open(os.path.join(SPEC_DIR, entry), encoding="utf-8") as handle:
            raw = json.load(handle)
        settings = []
        for item in raw["settings"]:
            sid, title, kind, default, opts = item
            if kind == "number" and opts is not None:
                opts = (opts[0], opts[1])
            settings.append((sid, title, kind, default, opts))
        FACES[slug] = {
            "app_name": raw["app_name"],
            "extra_strings": raw.get("extra_strings", {}),
            "settings": settings,
        }


load_json_specs()


def generate(name):
    spec = FACES[name]
    res_root = os.path.join(REPO, "faces", name, "resources")
    strings = {"AppName": spec["app_name"]}
    for k, v in spec.get("extra_strings", {}).items():
        strings[k] = v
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
