import Toybox.Application;
import Toybox.Lang;

// Settings lookup and high-contrast themes for Meridian.
module Cfg {
    // 0 Signal Cyan, 1 Electric Lime, 2 Amber, 3 Coral, 4 Azure, 5 Monochrome
    const ACCENTS = [0x00E5FF, 0xB8FF3B, 0xFFB000, 0xFF5A6E, 0x3B9EFF, 0xFFFFFF];
    const BACKGROUNDS = [0x000000, 0x0B0D12, 0x101318];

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

    function accent() as Number {
        var i = num("Theme", 0);
        if (i < 0 || i >= ACCENTS.size()) { return 0x00E5FF; }
        return ACCENTS[i] as Number;
    }

    function isMono() as Boolean {
        return num("Theme", 0) == 5;
    }

    function background() as Number {
        var i = num("BgColor", 0);
        if (i < 0 || i >= BACKGROUNDS.size()) { return 0x000000; }
        return BACKGROUNDS[i] as Number;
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
