import Toybox.Application;
import Toybox.Lang;

// Settings lookup and graphic editorial poster palettes for Lumen.
module Cfg {
    // [bg, veil, veilLine, hrCol, minCol, muted, aodAcc]
    const PALETTES = [
        [0xF5EFE4, 0xE8D8BE, 0xE64A2B, 0x151412, 0xE64A2B, 0x6B6257, 0xF2745A], // Bone & Coral (Light Editorial!)
        [0x102A70, 0x1A3D9A, 0xFFD43B, 0xF7F8FA, 0xFFD43B, 0x99B0E6, 0xFFD43B], // Klein Cobalt
        [0xDCE6D2, 0xC2D5B3, 0x1E5434, 0x152A1D, 0x266B40, 0x566D5B, 0x8AD9A4], // Matcha Ink (Light Sage!)
        [0x0C0E12, 0x19211B, 0xC8FF2E, 0xF5F3EB, 0xC8FF2E, 0x808A82, 0xC8FF2E]  // Obsidian Volt
    ];

    function value(key as String) as Application.Properties.ValueType? {
        try {
            return Application.Properties.getValue(key);
        } catch (e) {
            return null;
        }
    }

    function num(key as String, def as Number) as Number {
        var v = value(key);
        return (v instanceof Number) ? v : def;
    }

    function flag(key as String, def as Boolean) as Boolean {
        var v = value(key);
        return (v instanceof Boolean) ? v : def;
    }

    function palette() as Array<Number> {
        var i = num("Theme", 0);
        if (i < 0 || i >= PALETTES.size()) { i = 0; }
        return PALETTES[i] as Array<Number>;
    }

    function dim(c as Number, f as Float) as Number {
        if (f < 0.0) { f = 0.0; }
        if (f > 1.0) { f = 1.0; }
        var r = (((c >> 16) & 0xFF) * f).toNumber();
        var g = (((c >> 8) & 0xFF) * f).toNumber();
        var b = ((c & 0xFF) * f).toNumber();
        return (r << 16) | (g << 8) | b;
    }

    function lerp(c1 as Number, c2 as Number, t as Float) as Number {
        if (t <= 0.0) { return c1; }
        if (t >= 1.0) { return c2; }
        var r1 = (c1 >> 16) & 0xFF;
        var g1 = (c1 >> 8) & 0xFF;
        var b1 = c1 & 0xFF;
        var r = (r1 + (((c2 >> 16) & 0xFF) - r1) * t).toNumber();
        var g = (g1 + (((c2 >> 8) & 0xFF) - g1) * t).toNumber();
        var b = (b1 + ((c2 & 0xFF) - b1) * t).toNumber();
        return (r << 16) | (g << 8) | b;
    }
}
