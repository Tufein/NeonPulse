#!/usr/bin/env python3
"""Checks Connect IQ resources for a given face directory (reference drift & missing bitmaps).

Usage:
    python3 tools/check_face_resources.py faces/solstice
"""
import os
import re
import sys
import xml.etree.ElementTree as ET

REF_RE = re.compile(r"@(Strings|Drawables|Properties)\.([A-Za-z0-9_]+)")
CFG_RE = re.compile(r"Cfg\.[A-Za-z]+\(\s*\"([A-Za-z0-9_]+)\"")


def parse(root, path):
    try:
        return ET.parse(path).getroot()
    except (ET.ParseError, OSError) as error:
        print("ERROR: %s: %s" % (os.path.relpath(path, root), error))
        return None


def ids(elem, tag):
    return {e.get("id") for e in elem.iter(tag) if e.get("id")}


def refs_in(elem):
    values = list(elem.attrib.values()) + [elem.text or ""]
    for value in values:
        for match in REF_RE.finditer(value):
            yield match.group(1), match.group(2)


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
            values = [(col.text or "").strip().upper() for col in colors]
            if len(set(values)) != len(values):
                problems.append("%s contains duplicate color values" % tag)
    return problems


def check_face(root):
    res = os.path.join(root, "resources")
    manifest = os.path.join(root, "manifest.xml")
    strings = os.path.join(res, "strings", "strings.xml")
    properties = os.path.join(res, "properties", "properties.xml")
    settings = os.path.join(res, "settings", "settings.xml")
    drawables = os.path.join(res, "drawables", "drawables.xml")

    roots = {}
    for p in (manifest, strings, properties, settings, drawables):
        r = parse(root, p)
        if r is None:
            return 1
        roots[p] = r

    pools = {
        "Strings": ids(roots[strings], "string"),
        "Properties": ids(roots[properties], "property"),
        "Drawables": ids(roots[drawables], "bitmap"),
    }

    check_xmls = [manifest, settings]
    watchface_cfg = os.path.join(res, "configs", "watchface.xml")
    if os.path.isfile(watchface_cfg):
        cfg_root = parse(root, watchface_cfg)
        if cfg_root is None:
            return 1
        roots[watchface_cfg] = cfg_root
        check_xmls.append(watchface_cfg)

    failed = False
    if watchface_cfg in roots:
        for problem in check_watchface_config(roots[watchface_cfg]):
            print("ERROR: configs/watchface.xml: %s" % problem)
            failed = True
    for p in check_xmls:
        for elem in roots[p].iter():
            for kind, ident in refs_in(elem):
                if ident not in pools[kind]:
                    print("ERROR: %s references @%s.%s, which does not exist" % (os.path.relpath(p, root), kind, ident))
                    failed = True

    src_dir = os.path.join(root, "source")
    for entry in sorted(os.listdir(src_dir)):
        if not entry.endswith(".mc"):
            continue
        with open(os.path.join(src_dir, entry), encoding="utf-8") as handle:
            for line_no, line in enumerate(handle, 1):
                for key in CFG_RE.findall(line):
                    if key not in pools["Properties"]:
                        print("ERROR: %s:%d reads setting \"%s\", missing from properties.xml" % (entry, line_no, key))
                        failed = True

    for bitmap in roots[drawables].iter("bitmap"):
        filename = bitmap.get("filename")
        if filename and not os.path.isfile(os.path.join(os.path.dirname(drawables), filename)):
            print("ERROR: drawables.xml lists %s, which is missing" % filename)
            failed = True

    if failed:
        return 1
    print("OK [%s]: %d strings, %d settings, %d drawables, every reference resolves" % (
        os.path.basename(root.rstrip("/")), len(pools["Strings"]), len(pools["Properties"]), len(pools["Drawables"])
    ))
    return 0


def main():
    if len(sys.argv) < 2:
        print("Usage: python3 tools/check_face_resources.py <face-dir> [...]")
        return 1
    for arg in sys.argv[1:]:
        if check_face(os.path.abspath(arg)) != 0:
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
