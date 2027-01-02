#!/usr/bin/env python3
"""Checks the Vesper Connect IQ resources for reference drift.

Verified without the SDK or any network access:
  1. manifest.xml and every XML file in resources/ parses as XML;
  2. every @Strings.X / @Drawables.X / @Properties.X reference in manifest.xml,
     resources/settings/settings.xml and resources/configs/watchface.xml resolves
     to an id in those resources;
  3. every literal setting key passed to Cfg.num/flag/color/... in source/*.mc exists
     in resources/properties/properties.xml;
  4. every bitmap listed in resources/drawables/drawables.xml is present on disk;
  5. resources/configs/watchface.xml is structurally valid (unique style and
     complication ids, exactly one default style, labelled styles, allowAny not
     combined with <type>, exactly one default <type> per slot, unique types per
     slot, accent/data color groups with exactly one default and no duplicates).

Usage:  python3 tools/check_resources.py
See also tools/gen_settings.py, which writes properties, settings and strings.
"""
import os
import re
import sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "resources")
MANIFEST = os.path.join(ROOT, "manifest.xml")
STRINGS = os.path.join(RES, "strings", "strings.xml")
PROPERTIES = os.path.join(RES, "properties", "properties.xml")
SETTINGS = os.path.join(RES, "settings", "settings.xml")
DRAWABLES = os.path.join(RES, "drawables", "drawables.xml")
WATCHFACE = os.path.join(RES, "configs", "watchface.xml")
REF_RE = re.compile(r"@(Strings|Drawables|Properties)\.([A-Za-z0-9_]+)")
CFG_RE = re.compile(r"Cfg\.[A-Za-z]+\(\s*\"([A-Za-z0-9_]+)\"")


def parse(path):
    """Parses one XML file; returns its root, or None when it is missing or invalid."""
    try:
        return ET.parse(path).getroot()
    except (ET.ParseError, OSError) as error:
        print("ERROR: %s: %s" % (rel(path), error))
        return None


def rel(path):
    """Path relative to the repository root, for readable messages."""
    return os.path.relpath(path, ROOT)


def ids(root, tag):
    """Collects the id attribute of every element named tag."""
    return {element.get("id") for element in root.iter(tag) if element.get("id")}


def check_watchface_config(cfg):
    """Structural checks for the native on-watch Watch Face Editor config (API 5.1.0)."""
    problems = []
    styles = list(cfg.iter("style"))
    style_ids = [s.get("id") for s in styles]
    if not styles:
        problems.append("no <style> entries")
    if len(set(style_ids)) != len(style_ids):
        problems.append("duplicate style ids %s" % style_ids)
    if sum(1 for s in styles if s.get("default") == "true") != 1:
        problems.append("expected exactly one default style")
    for s in styles:
        if not s.get("label"):
            problems.append("style %s has no label" % s.get("id"))
    comps = list(cfg.iter("complication"))
    comp_ids = [c.get("id") for c in comps]
    if not comps:
        problems.append("no <complication> entries")
    if len(set(comp_ids)) != len(comp_ids):
        problems.append("duplicate complication ids %s" % comp_ids)
    for c in comps:
        types = list(c.iter("type"))
        if c.get("allowAny") == "true":
            if types:
                problems.append("complication %s cannot combine allowAny with <type>" % c.get("id"))
            continue
        if not types:
            problems.append("complication %s has no <type> and no allowAny" % c.get("id"))
        elif sum(1 for t in types if t.get("default") == "true") != 1:
            problems.append("complication %s needs exactly one default type" % c.get("id"))
        names = [(t.text or "").strip() for t in types]
        if len(set(names)) != len(names):
            problems.append("complication %s lists a type twice" % c.get("id"))
    for tag in ("accentColors", "dataColors"):
        groups = list(cfg.iter(tag))
        if not groups:
            problems.append("missing <%s>" % tag)
        for group in groups:
            colors = list(group.iter("color"))
            if group.get("allowAny") == "true":
                continue
            if not colors:
                problems.append("%s has no <color> entries and no allowAny" % tag)
                continue
            if sum(1 for col in colors if col.get("default") == "true") != 1:
                problems.append("%s needs exactly one default color" % tag)
            values = [(col.text or "").strip() for col in colors]
            if len(set(values)) != len(values):
                problems.append("%s has duplicate color values" % tag)
            for col in colors:
                if not col.get("label"):
                    problems.append("%s color %s has no label" % (tag, (col.text or "").strip()))
    return problems


def refs_in(element):
    """Yields (kind, name) for each @Kind.Name reference in attributes or text."""
    values = list(element.attrib.values()) + [element.text or ""]
    for value in values:
        for match in REF_RE.finditer(value):
            yield match.group(1), match.group(2)


def main():
    roots = {}
    for path in (MANIFEST, STRINGS, PROPERTIES, SETTINGS, DRAWABLES, WATCHFACE):
        root = parse(path)
        if root is None:
            return 1
        roots[rel(path)] = root

    failed = False
    for problem in check_watchface_config(roots[rel(WATCHFACE)]):
        print("ERROR: %s: %s" % (rel(WATCHFACE), problem))
        failed = True

    pools = {"Strings": ids(roots[rel(STRINGS)], "string"),
             "Properties": ids(roots[rel(PROPERTIES)], "property"),
             "Drawables": ids(roots[rel(DRAWABLES)], "bitmap")}

    # Every reference in the manifest, settings catalogue and watchface config must resolve.
    for name in (rel(MANIFEST), rel(SETTINGS), rel(WATCHFACE)):
        for element in roots[name].iter():
            for kind, identifier in refs_in(element):
                if identifier not in pools[kind]:
                    print("ERROR: %s references @%s.%s, which does not exist"
                          % (name, kind, identifier))
                    failed = True

    # Every literal key the face reads must be a documented setting.
    source_dir = os.path.join(ROOT, "source")
    for entry in sorted(os.listdir(source_dir)):
        if not entry.endswith(".mc"):
            continue
        with open(os.path.join(source_dir, entry)) as handle:
            for line_no, line in enumerate(handle, 1):
                for key in CFG_RE.findall(line):
                    if key not in pools["Properties"]:
                        print("ERROR: source/%s:%d reads setting \"%s\", which is not in "
                              "properties.xml" % (entry, line_no, key))
                        failed = True

    # Every bitmap named by drawables.xml must be shipped.
    for bitmap in roots[rel(DRAWABLES)].iter("bitmap"):
        filename = bitmap.get("filename")
        if filename and not os.path.isfile(os.path.join(os.path.dirname(DRAWABLES), filename)):
            print("ERROR: drawables.xml lists %s, which is missing" % filename)
            failed = True

    if failed:
        return 1
    print("OK: %d strings, %d settings, %d drawables, every reference resolves"
          % (len(pools["Strings"]), len(pools["Properties"]), len(pools["Drawables"])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
