import Toybox.Application;
import Toybox.Lang;

// Settings lookup and layered coastal landscape palettes for Tide.
module Cfg {
    // [skyTop, skyBot, sunOrb, crest, wave1, wave2, wave3, skyInk, skyMuted, seaInk, seaMuted, buoy, aodAcc]
    const PALETTES = [
        [0x133042, 0x397B90, 0xF5D28C, 0x9BEBEE, 0x1D596E, 0x10384A, 0x071C29, 0xF2FAFC, 0xAED4E0, 0xECF8FA, 0x86B4C4, 0xFFB84D, 0x6CE0EA], // Nordic Sea
        [0xB5DFF0, 0xE6F6FA, 0xFFF3B8, 0xFFFFFF, 0x3D94B8, 0x1C6588, 0x0D3852, 0x0D2A3D, 0x3A657A, 0xF2FAFC, 0x9AC8DC, 0xF05A3A, 0x69C8E8], // Pacific Daylight (Light Sky!)
        [0x3B253A, 0xE68858, 0xFFE3A8, 0xFFE0A8, 0x295268, 0x163345, 0x0A1A26, 0xFFF7EE, 0xF2CBB4, 0xFAF4EC, 0x99B4C2, 0xFFE07D, 0xF5A46B], // Golden Cove
        [0x161E24, 0x334850, 0xC4DCD6, 0x7AF2C8, 0x203A42, 0x14262D, 0x0A1419, 0xEDF6F5, 0x95B3AE, 0xEAF5F3, 0x7FA19C, 0x5CE8B6, 0x5CE8B6]  // Storm Slate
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
