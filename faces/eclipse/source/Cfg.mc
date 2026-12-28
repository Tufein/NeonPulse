import Toybox.Application;
import Toybox.Lang;

// Settings lookup, signature palette, and color blending helpers for Eclipse.
module Cfg {
    const ACCENTS = [0xF5F7FA, 0xFFAE42, 0x7DD3FC, 0x4ADE80];
    const ACCENTS2 = [0x94A3B8, 0xFFE0A3, 0xBAE6FD, 0xA7F3D0];
    const BG_COLOR = 0x090A0D;
    const SURFACE_COLOR = 0x12151C;
    const MUTED_COLOR = 0x868E9B;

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
        if (i < 0 || i >= ACCENTS.size()) { return ACCENTS[0] as Number; }
        return ACCENTS[i] as Number;
    }

    function accent2() as Number {
        var i = num("Theme", 0);
        if (i < 0 || i >= ACCENTS2.size()) { return ACCENTS2[0] as Number; }
        return ACCENTS2[i] as Number;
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
