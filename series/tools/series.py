#!/usr/bin/env python3
"""Generates every face of the watchface series from one table.

For each face in FACES it writes, under series/faces/<id>/:
  manifest.xml, monkey.jungle, resources/strings/strings.xml,
  resources/properties/properties.xml, resources/settings/settings.xml,
  resources/drawables/drawables.xml and resources/drawables/launcher_icon.png

Usage:
  python3 series/tools/series.py                 write all faces
  python3 series/tools/series.py --check         fail when the files are out of date (CI)
  python3 series/tools/series.py --sdk-devices DIR
        keep only device ids that exist in the Connect IQ SDK device folder, e.g.
        "$HOME/Library/Application Support/Garmin/ConnectIQ/Devices" on macOS,
        and print each id with its screen size, shape and display type.

Source code lives in series/common/source (shared) and series/faces/<id>/source.
"""
import argparse
import io
import json
import os
import sys
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))
SERIES = os.path.dirname(HERE)
FACES_DIR = os.path.join(SERIES, "faces")

# Devices. Priority: Fenix 8 and Venu (requested), then watches that share the same
# screen sizes, so the scaled layouts work without extra work.
#   AMOLED round 390 / 416 / 454, MIP round 260 / 280, Venu X1 rectangle 448x486.
DEVICES = [
    # Fenix 8 family
    "fenix843mm", "fenix847mm", "fenix8solar47mm", "fenix8solar51mm",
    "fenix8pro47mm", "fenixe", "enduro3",
    # Venu family
    "venu3", "venu3s", "venu441mm", "venu445mm", "venux1",
    # Same screens, little extra effort
    "fr970", "fr57042mm", "fr57047mm", "fr965", "fr265", "fr165",
    "vivoactive6", "vivoactive5",
    "epix2pro42mm", "epix2pro47mm", "epix2pro51mm",
]

FIELDS = ["None", "Battery", "Heart rate", "Steps", "Calories", "Active minutes",
          "Body battery", "Floors", "Distance", "Stress", "Altitude", "Temperature",
          "Notifications", "Next sunrise/sunset"]
COLORS = ["White", "Mint", "Red", "Amber", "Blue", "Pink", "Purple", "Orange",
          "Yellow", "Grey"]
TIME_FORMAT = ("TimeFormat", "Time format", "list", 0, ["Watch setting", "12 hour", "24 hour"])


def seconds(default):
    return ("ShowSeconds", "Show seconds (awake only)", "boolean", default, None)


# (id, title, kind, default, options); option lists become @Strings entries.
FACES = [
    {
        "id": "bitlevel", "name": "Bitlevel", "uuid": "c5d46609-4387-4f53-9086-923afee79efe",
        "icon": ("pixel", 0x00E5A0),
        "settings": [
            ("AccentColor", "XP bar color", "list", 1, COLORS),
            ("HeartColor", "Heart color", "list", 2, COLORS),
            ("XpField", "XP bar", "list", 3, FIELDS),
            ("Field1", "Left stat", "list", 2, FIELDS),
            ("Field2", "Right stat", "list", 6, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "ridgeline", "name": "Ridgeline", "uuid": "4301c24b-2108-4ad6-b923-b6c3759064e8",
        "icon": ("ridge", 0xFFB000),
        "settings": [
            ("AccentColor", "Accent color", "list", 3, COLORS),
            ("Sky", "Sky", "list", 0, ["Black", "Night blue"]),
            ("Field1", "Left field", "list", 10, FIELDS),
            ("Field2", "Middle field", "list", 13, FIELDS),
            ("Field3", "Right field", "list", 11, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "meridian", "name": "Meridian Chrono", "uuid": "121fbc93-470f-4fe8-8d50-a2e35746ae9a",
        "icon": ("dial", 0xFF7A1A),
        "settings": [
            ("AccentColor", "Accent color", "list", 7, COLORS),
            ("DialColor", "Dial", "list", 0, ["Black", "Navy", "Bronze", "Slate"]),
            ("Field1", "Left sub-dial", "list", 1, FIELDS),
            ("Field2", "Right sub-dial", "list", 3, FIELDS),
            ("Field3", "Bottom sub-dial", "list", 2, FIELDS),
            seconds(True),
        ],
    },
    {
        "id": "stacked", "name": "Stacked Hours", "uuid": "a1ecb1f9-85c2-4585-a467-06a52603b845",
        "icon": ("stack", 0x2FA8FF),
        "settings": [
            ("AccentColor", "Hours color", "list", 4, COLORS),
            ("MinuteColor", "Minutes color", "list", 0, COLORS),
            ("Field1", "Upper field", "list", 3, FIELDS),
            ("Field2", "Lower field", "list", 2, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "gridwork", "name": "Gridwork", "uuid": "e50b5620-8705-467f-87cf-1dad6bd0a37e",
        "icon": ("grid", 0x00E5A0),
        "settings": [
            ("AccentColor", "Accent color", "list", 1, COLORS),
            ("Field1", "Tile 1 (top left)", "list", 3, FIELDS),
            ("Field2", "Tile 2 (top middle)", "list", 2, FIELDS),
            ("Field3", "Tile 3 (top right)", "list", 6, FIELDS),
            ("Field4", "Tile 4 (bottom left)", "list", 4, FIELDS),
            ("Field5", "Tile 5 (bottom middle)", "list", 11, FIELDS),
            ("Field6", "Tile 6 (bottom right)", "list", 13, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "sunpath", "name": "Sunpath 24", "uuid": "a13b9cd7-97ea-4d9f-b691-c2ccfab6edfc",
        "icon": ("sun", 0xFFB000),
        "settings": [
            ("AccentColor", "Daylight color", "list", 3, COLORS),
            ("Field1", "Bottom field", "list", 1, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "tidewave", "name": "Tidewave", "uuid": "552b9c5c-607d-4354-a1aa-6098f3cd36bb",
        "icon": ("wave", 0x2FA8FF),
        "settings": [
            ("AccentColor", "Water color", "list", 4, COLORS),
            ("WaterField", "Water level", "list", 1, FIELDS),
            ("Field1", "Left field", "list", 3, FIELDS),
            ("Field2", "Right field", "list", 2, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "lunaris", "name": "Lunaris", "uuid": "61825c89-b5a5-4126-9973-1f7285c9c5a8",
        "icon": ("moon", 0xE8E4D8),
        "settings": [
            ("AccentColor", "Phase name color", "list", 0, COLORS),
            ("Field1", "Bottom field", "list", 13, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "synthline", "name": "Synthline 84", "uuid": "967e8275-c2bb-4abb-a8b8-85c51c11d60c",
        "icon": ("synth", 0xFF4FA3),
        "settings": [
            ("AccentColor", "Grid color", "list", 5, COLORS),
            ("Field1", "Left field", "list", 3, FIELDS),
            ("Field2", "Right field", "list", 2, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "rackclock", "name": "Rackclock", "uuid": "79ab9935-f247-4a3b-800f-b634f84900fc",
        "icon": ("binary", 0x00E5A0),
        "settings": [
            ("AccentColor", "LED color", "list", 1, COLORS),
            ("Field1", "Left field", "list", 1, FIELDS),
            ("Field2", "Right field", "list", 2, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "plainwords", "name": "Plain Words", "uuid": "4acc2e0d-969b-4053-ab71-9d772ee35a7e",
        "icon": ("words", 0xFFB000),
        "settings": [
            ("AccentColor", "Hour color", "list", 3, COLORS),
            ("Field1", "Bottom field", "list", 3, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "phosphor", "name": "Phosphor Term", "uuid": "fca40c23-a589-40eb-903a-5aeac29d6db8",
        "icon": ("term", 0x33FF66),
        "settings": [
            ("Phosphor", "Screen color", "list", 0, ["Green", "Amber", "White"]),
            ("Scanlines", "Scanlines", "boolean", True, None),
            ("Field1", "Line 1", "list", 1, FIELDS),
            ("Field2", "Line 2", "list", 2, FIELDS),
            ("Field3", "Line 3", "list", 3, FIELDS),
            ("Field4", "Line 4", "list", 6, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    # ---- Third batch (2026-11-30): the collection grows to 24 ----
    {
        "id": "segment", "name": "Segment Seven", "uuid": "1f871ce6-e790-4534-a0c1-8109b2c2beb5",
        "icon": ("seg", 0x161C14),
        "settings": [
            ("LcdStyle", "Screen", "list", 0, ["Grey LCD", "Blue LCD", "Inverted (black)"]),
            ("Field1", "Left field", "list", 3, FIELDS),
            ("Field2", "Right field", "list", 1, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "radar", "name": "Radarscope", "uuid": "aea54d91-f0ae-44dc-bd0f-e18d8e00beb5",
        "icon": ("radar", 0x00E5A0),
        "settings": [
            ("AccentColor", "Scope color", "list", 1, COLORS),
            ("Field1", "Blip 1 (upper left)", "list", 3, FIELDS),
            ("Field2", "Blip 2 (upper right)", "list", 2, FIELDS),
            ("Field3", "Blip 3 (bottom)", "list", 6, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "odometer", "name": "Odometer", "uuid": "1e8099dc-7f86-4b89-a52a-b021d80f4df0",
        "icon": ("odo", 0xF2F2F2),
        "settings": [
            ("AccentColor", "Last drum color", "list", 0, COLORS),
            ("Rolling", "Last drum rolls over (awake only)", "boolean", True, None),
            ("Field1", "Counter", "list", 3, FIELDS),
            ("Field2", "Bottom field", "list", 1, FIELDS),
            TIME_FORMAT,
        ],
    },
    {
        "id": "redline", "name": "Redline", "uuid": "bb533448-91bd-4e4d-9eec-d809b965063e",
        "icon": ("gauge", 0xFF7A1A),
        "settings": [
            ("AccentColor", "Needle color", "list", 7, COLORS),
            ("NeedleField", "Needle shows", "list", 2, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "orrery", "name": "Orrery", "uuid": "75482c20-a362-4555-b5b2-8ddaaaf81a2c",
        "icon": ("orrery", 0xFF7A1A),
        "settings": [
            ("AccentColor", "Hour planet color", "list", 7, COLORS),
            ("Field1", "Bottom field", "list", 13, FIELDS),
            ("ShowSeconds", "Seconds moon (awake only)", "boolean", True, None),
            TIME_FORMAT,
        ],
    },
    {
        "id": "splitflap", "name": "Splitflap", "uuid": "2f412b5e-3ea5-4fe5-a731-d62cde2d2eb9",
        "icon": ("flap", 0xFFB000),
        "settings": [
            ("AccentColor", "Date color", "list", 3, COLORS),
            ("Field1", "Left field", "list", 3, FIELDS),
            ("Field2", "Right field", "list", 2, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "bauform", "name": "Bauform", "uuid": "b86ced32-5637-4d71-9ff4-be3e936a7d51",
        "icon": ("bauhaus", 0xD7322B),
        "settings": [
            ("Scheme", "Colors", "list", 0, ["Classic on paper", "Classic on black", "Mono on paper"]),
            ("Field1", "Field", "list", 3, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "ringstack", "name": "Ringstack", "uuid": "0acbc8d4-ad3c-4111-9ac4-f041f0cc0943",
        "icon": ("rings", 0xFF3B5C),
        "settings": [
            ("Field1", "Outer ring", "list", 3, FIELDS),
            ("Ring1Color", "Outer ring color", "list", 2, COLORS),
            ("Field2", "Middle ring", "list", 5, FIELDS),
            ("Ring2Color", "Middle ring color", "list", 1, COLORS),
            ("Field3", "Inner ring", "list", 6, FIELDS),
            ("Ring3Color", "Inner ring color", "list", 4, COLORS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "pulseline", "name": "Pulseline", "uuid": "de1e8049-767c-43fc-9fda-7399d0cb5e19",
        "icon": ("ecg", 0xFF3B5C),
        "settings": [
            ("AccentColor", "Trace color", "list", 2, COLORS),
            ("Field1", "Middle field", "list", 1, FIELDS),
            ("Field2", "Right field", "list", 9, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "contour", "name": "Contour", "uuid": "fff53078-afcc-473b-a59b-fb97b965d834",
        "icon": ("topo", 0xFF7A1A),
        "settings": [
            ("AccentColor", "Map color", "list", 7, COLORS),
            ("Field1", "Summit field", "list", 10, FIELDS),
            ("Field2", "Left field", "list", 11, FIELDS),
            ("Field3", "Right field", "list", 13, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
    {
        "id": "marquee", "name": "Marquee", "uuid": "a8a2a52d-ea9c-4830-bc14-1d8e39be6997",
        "icon": ("marquee", 0xFFB000),
        "settings": [
            ("AccentColor", "LED color", "list", 3, COLORS),
            ("Field1", "Ticker field 1", "list", 3, FIELDS),
            ("Field2", "Ticker field 2", "list", 2, FIELDS),
            ("ShowSeconds", "Seconds bar (awake only)", "boolean", True, None),
            TIME_FORMAT,
        ],
    },
    {
        "id": "vinyl", "name": "Vinyl 33", "uuid": "96735342-18ca-44b5-b519-48016d4ac1fc",
        "icon": ("vinyl", 0xFF7A1A),
        "settings": [
            ("AccentColor", "Label color", "list", 7, COLORS),
            ("ArmField", "Tone arm follows", "list", 1, FIELDS),
            ("Field1", "Label field", "list", 3, FIELDS),
            seconds(False), TIME_FORMAT,
        ],
    },
]

JUNGLE = """project.manifest = manifest.xml
# Shared series code first, then this face's own code and resources.
base.sourcePath = ../../common/source;source
base.resourcePath = resources
"""


def manifest(face, devices):
    products = "\n".join('            <iq:product id="%s"/>' % d for d in devices)
    return """<?xml version="1.0"?>
<!-- Generated by series/tools/series.py. Edit the FACES table there, not this file. -->
<iq:manifest xmlns:iq="http://www.garmin.com/xml/connectiq" version="3">
    <iq:application entry="SeriesApp" id="%s" launcherIcon="@Drawables.LauncherIcon" minApiLevel="4.2.0" name="@Strings.AppName" type="watchface">
        <iq:products>
%s
        </iq:products>
        <iq:permissions>
            <iq:uses-permission id="SensorHistory"/>
        </iq:permissions>
        <iq:languages>
            <iq:language>eng</iq:language>
        </iq:languages>
        <iq:barrels/>
    </iq:application>
</iq:manifest>
""" % (face["uuid"], products)


def resources(face):
    """Returns (strings, properties, settings) XML for one face."""
    strings = [("AppName", face["name"])]
    option_ids = {}

    def option(text):
        if text not in option_ids:
            option_ids[text] = "Opt%d" % len(option_ids)
            strings.append((option_ids[text], text))
        return option_ids[text]

    props, sets = [], []
    for key, title, kind, default, options in face["settings"]:
        strings.append((key, title))
        if kind == "boolean":
            props.append('<property id="%s" type="boolean">%s</property>' % (key, str(default).lower()))
            sets.append('<setting propertyKey="@Properties.%s" title="@Strings.%s">'
                        '<settingConfig type="boolean"/></setting>' % (key, key))
        else:
            props.append('<property id="%s" type="number">%d</property>' % (key, default))
            entries = "\n".join('<listEntry value="%d">@Strings.%s</listEntry>' % (i, option(o))
                                for i, o in enumerate(options))
            sets.append('<setting propertyKey="@Properties.%s" title="@Strings.%s">'
                        '<settingConfig type="list">\n%s\n</settingConfig></setting>' % (key, key, entries))
    s = "<strings>\n%s\n</strings>\n" % "\n".join(
        '<string id="%s">%s</string>' % (i, escape(t)) for i, t in strings)
    p = "<properties>\n%s\n</properties>\n" % "\n".join(props)
    st = "<settings>\n%s\n</settings>\n" % "\n".join(sets)
    return s, p, st


DRAWABLES = """<drawables>
    <bitmap id="LauncherIcon" filename="launcher_icon.png"/>
</drawables>
"""


def icon_png(kind, color):
    """Draws a 70x70 launcher icon; returns PNG bytes (needs Pillow)."""
    from PIL import Image, ImageDraw, ImageFont
    size, k = 70, 4  # draw at 4x and downscale for smooth edges
    big = size * k
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rgb = ((color >> 16) & 255, (color >> 8) & 255, color & 255, 255)
    white = (255, 255, 255, 255)
    d.ellipse([0, 0, big - 1, big - 1], fill=(14, 17, 22, 255))
    c = big // 2
    if kind == "pixel":
        p = 18
        heart = ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]
        x0, y0 = c - 7 * p // 2, c - 3 * p
        for r, row in enumerate(heart):
            for col, ch in enumerate(row):
                if ch == "1":
                    d.rectangle([x0 + col * p, y0 + r * p, x0 + col * p + p - 2, y0 + r * p + p - 2],
                                fill=(255, 59, 92, 255))
        d.rectangle([c - 90, c + 70, c + 90, c + 90], fill=rgb)
    elif kind == "ridge":
        d.ellipse([c + 20, c - 90, c + 70, c - 40], fill=(255, 200, 48, 255))
        d.polygon([(10, c + 60), (c - 60, c - 30), (c - 20, c + 10), (c + 30, c - 50),
                   (big - 10, c + 60), (big - 30, big - 60), (30, big - 60)], fill=rgb)
    elif kind == "dial":
        d.ellipse([30, 30, big - 30, big - 30], outline=white, width=10)
        d.line([c, c, c, 60], fill=white, width=14)
        d.line([c, c, c + 70, c + 30], fill=rgb, width=14)
        d.ellipse([c - 14, c - 14, c + 14, c + 14], fill=rgb)
    elif kind == "stack":
        d.rectangle([c - 70, 50, c - 10, 130], fill=rgb)
        d.rectangle([c + 10, 50, c + 70, 130], fill=rgb)
        d.rectangle([c - 70, 150, c - 10, 230], fill=white)
        d.rectangle([c + 10, 150, c + 70, 230], fill=white)
    elif kind == "grid":
        w, g = 56, 10
        x0, y0 = c - (3 * w + 2 * g) // 2, c - (2 * w + g) // 2
        for i in range(6):
            x, y = x0 + (i % 3) * (w + g), y0 + (i // 3) * (w + g)
            d.rounded_rectangle([x, y, x + w, y + w], radius=10, fill=(40, 46, 56, 255))
            d.rectangle([x + 8, y + 8, x + w - 8, y + 16], fill=rgb)
    elif kind == "sun":
        d.ellipse([24, 24, big - 24, big - 24], outline=(22, 36, 74, 255), width=22)
        d.arc([24, 24, big - 24, big - 24], start=200, end=340, fill=rgb, width=22)
        d.ellipse([c - 22, 6, c + 22, 50], fill=(255, 216, 74, 255))
    elif kind == "wave":
        import math as _m
        back = [(x, c - 10 + 20 * _m.sin(x / 28.0 + 1.7)) for x in range(0, big + 8, 8)] + [(big, big), (0, big)]
        d.polygon(back, fill=tuple(v // 2 for v in rgb[:3]) + (255,))
        pts = [(x, c + 10 + 24 * _m.sin(x / 30.0)) for x in range(0, big + 8, 8)] + [(big, big), (0, big)]
        d.polygon(pts, fill=rgb)
    elif kind == "moon":
        d.ellipse([50, 50, big - 50, big - 50], fill=rgb)
        d.ellipse([20, 40, big - 90, big - 60], fill=(14, 17, 22, 255))
    elif kind == "synth":
        for i in range(6):
            col = (255, 210 - i * 25, 63 + i * 15, 255)
            d.rectangle([c - 80, 50 + i * 26, c + 80, 50 + i * 26 + 18 - i * 2], fill=col)
        mask = Image.new("L", (big, big), 0)
        ImageDraw.Draw(mask).pieslice([c - 90, 60, c + 90, 240], 180, 360, fill=255)
        bg = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        img = Image.composite(img, bg, mask)
        d = ImageDraw.Draw(img)
        d.ellipse([0, 0, big - 1, big - 1], outline=(14, 17, 22, 255), width=1)
        base = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        ImageDraw.Draw(base).ellipse([0, 0, big - 1, big - 1], fill=(18, 5, 42, 255))
        base.alpha_composite(img)
        img = base
        d = ImageDraw.Draw(img)
        for k in range(1, 5):
            y = 150 + k * k * 6
            d.line([30, y, big - 30, y], fill=rgb, width=4)
    elif kind == "binary":
        s, g = 40, 12
        x0, y0 = c - (4 * s + 3 * g) // 2, c - (4 * s + 3 * g) // 2
        lit = {(0, 3), (1, 0), (1, 3), (2, 1), (3, 0), (3, 2)}
        for col in range(4):
            for row in range(4):
                fill = rgb if (col, row) in lit else (40, 46, 56, 255)
                d.rounded_rectangle([x0 + col * (s + g), y0 + row * (s + g), x0 + col * (s + g) + s,
                                     y0 + row * (s + g) + s], radius=8, fill=fill)
    elif kind == "words":
        f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 64)
        d.text((c, c - 40), "TEN", font=f, fill=white, anchor="mm")
        d.text((c, c + 40), "PAST", font=f, fill=rgb, anchor="mm")
    elif kind == "term":
        f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf", 96)
        d.text((c - 20, c), ">", font=f, fill=rgb, anchor="mm")
        d.rectangle([c + 30, c - 40, c + 70, c + 40], fill=rgb)
    elif kind == "seg":
        d.ellipse([0, 0, big - 1, big - 1], fill=(180, 192, 162, 255))
        ink = (22, 28, 20, 255)
        for x0 in (c - 86, c + 10):
            d.polygon([(x0 + 8, 76), (x0 + 68, 76), (x0 + 60, 90), (x0 + 16, 90)], fill=ink)
            d.polygon([(x0 + 70, 80), (x0 + 76, 136), (x0 + 64, 136), (x0 + 58, 92)], fill=ink)
            d.polygon([(x0 + 72, 144), (x0 + 66, 200), (x0 + 54, 188), (x0 + 60, 144)], fill=ink)
            d.polygon([(x0 + 4, 196), (x0 + 60, 196), (x0 + 52, 210), (x0 - 4, 210)], fill=ink)
    elif kind == "radar":
        for r in (40, 80, 120):
            d.ellipse([c - r, c - r, c + r, c + r], outline=tuple(v // 3 for v in rgb[:3]) + (255,), width=4)
        d.pieslice([c - 120, c - 120, c + 120, c + 120], 250, 290, fill=tuple(v // 2 for v in rgb[:3]) + (255,))
        d.line([c, c, c + 41, c - 113], fill=rgb, width=8)
        d.ellipse([c - 70, c - 60, c - 46, c - 36], fill=rgb)
        d.ellipse([c + 50, c + 40, c + 74, c + 64], fill=rgb)
    elif kind == "odo":
        for i, x0 in enumerate((c - 110, c - 54, c + 2, c + 58)):
            last = i == 3
            d.rectangle([x0, c - 50, x0 + 50, c + 50], fill=rgb if last else (30, 30, 34, 255))
        f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 70)
        for i, (x0, ch) in enumerate(zip((c - 110, c - 54, c + 2, c + 58), "1008")):
            d.text((x0 + 25, c), ch, font=f, fill=(16, 16, 16, 255) if i == 3 else white, anchor="mm")
    elif kind == "gauge":
        d.arc([30, 30, big - 30, big - 30], start=150, end=390, fill=white, width=14)
        d.arc([30, 30, big - 30, big - 30], start=345, end=390, fill=(216, 30, 30, 255), width=14)
        d.line([c, c, c + 70, c - 80], fill=rgb, width=16)
        d.ellipse([c - 20, c - 20, c + 20, c + 20], fill=(60, 60, 60, 255))
    elif kind == "orrery":
        d.ellipse([c - 90, c - 90, c + 90, c + 90], outline=(50, 58, 84, 255), width=4)
        d.ellipse([c - 36, c - 36, c + 36, c + 36], fill=(255, 194, 58, 255))
        d.ellipse([c + 46, c - 82, c + 86, c - 42], fill=rgb)
        d.ellipse([c + 30, c - 70, c + 102, c - 54], outline=rgb, width=5)
    elif kind == "flap":
        f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 90)
        for x0, ch in ((c - 96, "0"), (c + 6, "8")):
            d.rounded_rectangle([x0, c - 64, x0 + 90, c + 64], radius=10, fill=(38, 42, 49, 255))
            d.rectangle([x0, c, x0 + 90, c + 64 - 10], fill=(27, 30, 35, 255))
            d.text((x0 + 45, c), ch, font=f, fill=rgb, anchor="mm")
            d.rectangle([x0, c - 3, x0 + 90, c + 3], fill=(0, 0, 0, 255))
    elif kind == "bauhaus":
        d.ellipse([0, 0, big - 1, big - 1], fill=(238, 231, 215, 255))
        d.rectangle([c + 20, 20, big - 20, c - 10], fill=(31, 78, 156, 255))
        d.pieslice([c - 130, c + 30, c + 30, big + 100], 180, 360, fill=(242, 183, 5, 255))
        d.rectangle([c + 8, 0, c + 20, c + 40], fill=(17, 17, 17, 255))
        d.rectangle([0, c + 30, big, c + 42], fill=(17, 17, 17, 255))
        d.ellipse([c - 110, c - 110, c + 10, c + 10], fill=rgb)
    elif kind == "rings":
        cols = [(255, 59, 92, 255), (0, 229, 160, 255), (47, 168, 255, 255)]
        for i, (r, end) in enumerate(((112, 200), (84, 140), (56, 250))):
            d.arc([c - r, c - r, c + r, c + r], start=0, end=360, fill=tuple(v // 4 for v in cols[i][:3]) + (255,), width=22)
            d.arc([c - r, c - r, c + r, c + r], start=-90, end=-90 + end, fill=cols[i], width=22)
    elif kind == "ecg":
        pts = [(20, c), (90, c), (105, c - 14), (120, c), (140, c), (150, c + 20), (165, c - 100), (182, c + 50),
               (195, c), (220, c), (235, c - 24), (255, c), (big - 10, c)]
        d.line(pts, fill=rgb, width=12, joint="curve")
    elif kind == "topo":
        import math as _m
        for k in range(1, 7):
            base = k * 30
            pts = []
            for j in range(73):
                a = j * 2 * _m.pi / 72
                r = base * (1 + 0.13 * _m.sin(3 * a + k * 0.4) + 0.06 * _m.sin(5 * a - k * 0.9))
                pts.append((c - 30 + _m.cos(a) * r, c - 30 + _m.sin(a) * r))
            d.line(pts, fill=rgb if k % 5 == 0 else tuple(int(v * 0.6) for v in rgb[:3]) + (255,), width=8 if k % 5 == 0 else 5)
        d.polygon([(c - 30, c - 48), (c - 14, c - 18), (c - 46, c - 18)], fill=white)
    elif kind == "marquee":
        p = 26
        digit = ["01110", "10001", "10011", "10101", "11001", "10001", "01110"]
        for row in range(9):
            for col in range(9):
                lit = 1 <= row <= 7 and 2 <= col <= 6 and digit[row - 1][col - 2] == "1"
                x, y = c + (col - 4) * p, c + (row - 4) * p
                d.ellipse([x - 9, y - 9, x + 9, y + 9], fill=rgb if lit else tuple(v // 6 for v in rgb[:3]) + (255,))
    elif kind == "vinyl":
        d.ellipse([20, 20, big - 20, big - 20], fill=(18, 18, 18, 255))
        for r in range(50, 120, 10):
            d.ellipse([c - r, c - r, c + r, c + r], outline=(40, 40, 40, 255), width=3)
        d.ellipse([c - 44, c - 44, c + 44, c + 44], fill=rgb)
        d.ellipse([c - 6, c - 6, c + 6, c + 6], fill=(0, 0, 0, 255))
        d.line([c + 100, c - 100, c + 96, c - 10], fill=(190, 190, 190, 255), width=12)
        d.ellipse([c + 84, c - 116, c + 116, c - 84], fill=(150, 150, 150, 255))
    # Keep every icon inside its round badge.
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, big - 1, big - 1], fill=255)
    img.putalpha(Image.composite(img.getchannel("A"), Image.new("L", (big, big), 0), mask))
    img = img.resize((size, size), Image.LANCZOS)
    out = io.BytesIO()
    img.save(out, format="PNG", optimize=True)
    return out.getvalue()


def sdk_devices(path):
    """Reads compiler.json of each SDK device; returns {id: description}."""
    found = {}
    for dev in sorted(os.listdir(path)):
        cfg = os.path.join(path, dev, "compiler.json")
        if not os.path.isfile(cfg):
            continue
        try:
            with open(cfg) as f:
                data = json.load(f)
        except (OSError, ValueError):
            continue
        res = data.get("resolution", {})
        found[dev] = "%sx%s %s %s" % (res.get("width", "?"), res.get("height", "?"),
                                     data.get("deviceFamily", ""), data.get("displayType", ""))
    return found


def outputs(devices):
    """Every generated file: {path: bytes}."""
    files = {}
    for face in FACES:
        base = os.path.join(FACES_DIR, face["id"])
        res = os.path.join(base, "resources")
        s, p, st = resources(face)
        files[os.path.join(base, "manifest.xml")] = manifest(face, devices).encode()
        files[os.path.join(base, "monkey.jungle")] = JUNGLE.encode()
        files[os.path.join(res, "strings", "strings.xml")] = s.encode()
        files[os.path.join(res, "properties", "properties.xml")] = p.encode()
        files[os.path.join(res, "settings", "settings.xml")] = st.encode()
        files[os.path.join(res, "drawables", "drawables.xml")] = DRAWABLES.encode()
    return files


def missing_keys():
    """Setting keys read in a face's source (Kit.num/flag/color) that the face does not define."""
    import re
    pat = re.compile(r'Kit\.(?:num|flag|color)\(\s*"([A-Za-z0-9_]+)"')
    problems = []
    common = os.path.join(SERIES, "common", "source")
    shared = set()
    for fn in os.listdir(common):
        shared |= set(pat.findall(open(os.path.join(common, fn)).read()))
    for face in FACES:
        keys = {s[0] for s in face["settings"]}
        src = os.path.join(FACES_DIR, face["id"], "source")
        used = set(shared)
        consts = set()
        for fn in os.listdir(src):
            text = open(os.path.join(src, fn)).read()
            used |= set(pat.findall(text))
            # KEYS arrays such as ["Field1", "Field2"] passed to Kit.num(KEYS[i])
            consts |= set(re.findall(r'"(Field[0-9])"', text))
        used |= consts
        for k in sorted(used - keys):
            # TimeFormat falls back to the watch setting when a face has no such option.
            if k != "TimeFormat":
                problems.append("%s: setting %s is read but not defined" % (face["id"], k))
    return problems


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true", help="fail when generated files are out of date")
    ap.add_argument("--sdk-devices", help="Connect IQ SDK Devices folder; drops unknown device ids")
    args = ap.parse_args()

    devices = list(DEVICES)
    if args.sdk_devices:
        known = sdk_devices(args.sdk_devices)
        for d in DEVICES:
            print("%-18s %s" % (d, known.get(d, "NOT IN SDK - skipped")))
        devices = [d for d in DEVICES if d in known]

    files = outputs(devices)
    stale = []
    for path, data in sorted(files.items()):
        old = open(path, "rb").read() if os.path.exists(path) else None
        if old == data:
            continue
        stale.append(os.path.relpath(path, SERIES))
        if not args.check:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(data)
    if not args.check:
        # Icons are binary and only (re)drawn when missing, so CI does not need Pillow.
        for face in FACES:
            png = os.path.join(FACES_DIR, face["id"], "resources", "drawables", "launcher_icon.png")
            if not os.path.exists(png):
                kind, color = face["icon"]
                with open(png, "wb") as f:
                    f.write(icon_png(kind, color))
                stale.append(os.path.relpath(png, SERIES))
    problems = missing_keys()
    for msg in problems:
        print("ERROR: " + msg)
    if problems:
        return 1
    if args.check and stale and not args.sdk_devices:
        print("Out of date, run python3 series/tools/series.py:\n  " + "\n  ".join(stale))
        return 1
    for s in stale:
        print(("stale: " if args.check else "wrote: ") + s)
    return 0


if __name__ == "__main__":
    sys.exit(main())
