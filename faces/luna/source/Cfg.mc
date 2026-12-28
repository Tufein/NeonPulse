import Toybox.Application;
import Toybox.Lang;

// Settings lookup and celestial astronomical observatory palettes for Luna.
module Cfg {
    // [sky, skyInner, brass, orbit, moonLit, moonCrater, moonDark, ink, muted, aodAcc]
    const PALETTES = [
        [0x090D22, 0x131B3E, 0xE0C180, 0x333D6B, 0xF5EDD8, 0xD8CCB2, 0x141A36, 0xF7F1E4, 0x909AC0, 0xE0C180], // Royal Brass
        [0x080B12, 0x151B2A, 0xC8D6EB, 0x2E3850, 0xEDF3FC, 0xCDD8E8, 0x121724, 0xF2F6FC, 0x8290A8, 0xC8D6EB], // Obsidian Silver
        [0x160A18, 0x2C1430, 0xF2B8B0, 0x522C52, 0xFAF0EE, 0xDFCAC6, 0x201024, 0xFCF4F2, 0xB892AC, 0xF2B8B0], // Rose Nebula
        [0x071412, 0x102A25, 0xDEC684, 0x234D42, 0xF2F5EC, 0xD2DACA, 0x0D201C, 0xF0F7F4, 0x80A69A, 0xDEC684]  // Midnight Emerald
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
