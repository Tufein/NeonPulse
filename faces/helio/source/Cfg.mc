import Toybox.Application;
import Toybox.Lang;

// Settings lookup and warm ceramic / Mediterranean sunlit palettes for Helio.
module Cfg {
    // [sky, skyHalo, sun, card, cardLine, ink, muted, handLight, handDark, secCol, aodAcc]
    const PALETTES = [
        [0xEFE5D1, 0xF7CFA0, 0xD95929, 0xE2D4BA, 0xC2B193, 0x1E1813, 0x6E5E4F, 0x2C231D, 0x15110E, 0xD94526, 0xF2B866], // Tuscan Ivory (Light!)
        [0x3B2119, 0x6E3925, 0xF59D42, 0x261510, 0x573428, 0xFAF0E4, 0xC2A08D, 0xFAF0E4, 0xD4BFA8, 0xFF7043, 0xF59D42], // Desert Clay
        [0x1E212B, 0x3D3735, 0xF2BA49, 0x151720, 0x363A47, 0xF7F1E3, 0x9C978D, 0xF7F1E3, 0xCFC6B4, 0xF2BA49, 0xF2BA49], // Golden Dusk
        [0xE4E7E2, 0xC6D8D4, 0x276B73, 0xD3D8D1, 0xA8B3AD, 0x182225, 0x5A6A6C, 0x253438, 0x131C1E, 0xD45A32, 0x7EC8CE]  // Nordic Sand (Light!)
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
