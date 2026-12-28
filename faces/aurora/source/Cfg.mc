import Toybox.Application;
import Toybox.Lang;

// Settings lookup and multi-layer northern lights palettes for Aurora.
module Cfg {
    // [skyTop, skyLow, rib1, rib2, rib3, fjord, ink, muted]
    const PALETTES = [
        [0x040B14, 0x0A2430, 0x1DF2A4, 0x00C4D4, 0x7A6BFF, 0x050C12, 0xF2FAF7, 0x84B3A4], // Boreal Emerald
        [0x090516, 0x20103C, 0xCC7DFF, 0xFF66B3, 0x48C9F5, 0x070412, 0xF8F3FF, 0xB29DD0], // Polar Violet
        [0x150610, 0x301226, 0xFF7CA5, 0xFFB066, 0x9C78FF, 0x0E050C, 0xFFF4F7, 0xC89AA8], // Arctic Rose
        [0x040E1A, 0x0E2E46, 0x7CE8FF, 0x35F2D4, 0xE2F7FF, 0x040A12, 0xF2FAFF, 0x8EB6CE]  // Solar Ice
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
