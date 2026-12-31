import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Dedicated Drawable returned to WatchFaceDelegate.getComplicationDrawable() so the
// native fenix 8 Watch Face Editor highlights the selected cockpit telemetry pod cleanly.
class TileHighlightDrawable extends WatchUi.Drawable {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;

    private var _rad as Number = 9;
    private var _variant as Number = 0;
    private var _val as String = "--";
    private var _lbl as String = "DATA";
    private var _frac as Float = -1.0;
    private var _acc as Number = Cfg.DEFAULT_ACCENT;
    private var _secAcc as Number = 0xFF9F1C;
    private var _dataCol as Number = Cfg.DEFAULT_DATA;
    private var _pureBlack as Boolean = false;
    private var _valFont as FontType = Graphics.FONT_SMALL;
    private var _lblFont as FontType = Graphics.FONT_XTINY;
    // RC-6: colors and bounding box precomputed once in configure().
    private var _fillCol as Number = 0;
    private var _specCol as Number = 0;
    private var _lblColCached as Number = 0;
    private var _lblColCapsule as Number = 0;
    private var _barDimCol as Number = 0;
    private var _bbox as Graphics.BoundingBox? = null;
    private var _pts as Array<Array<Numeric>>;

    function initialize() {
        Drawable.initialize({
            :identifier => "VelocitaPodHighlight",
            :locX => 0,
            :locY => 0,
            :width => 94,
            :height => 62,
            :visible => true
        });
        _pts = [
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0],
            [0.0, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]
        ];
    }

    function configure(rect as Array<Number>, val as String, lbl as String, frac as Float,
                       acc as Number, secAcc as Number, dataCol as Number, pureBlack as Boolean,
                       valFont as FontType, lblFont as FontType) as Void {
        locX = rect[0];
        locY = rect[1];
        width = rect[2];
        height = rect[3];
        _rad = rect[4];
        _variant = rect[5];
        _val = val;
        _lbl = lbl;
        _frac = frac;
        _acc = acc;
        _secAcc = secAcc;
        _dataCol = dataCol;
        _pureBlack = pureBlack;
        _valFont = valFont;
        _lblFont = lblFont;
        _fillCol = _pureBlack ? 0x000000 : Cfg.lerp(Cfg.POD_BG_ALT, _acc, 0.12);
        _specCol = Cfg.lerp(_secAcc, 0xFFFFFF, 0.45);
        _lblColCached = Cfg.lerp(Cfg.MUTED_LABEL, _secAcc, 0.22);
        _lblColCapsule = Cfg.lerp(Cfg.MUTED_LABEL, _secAcc, 0.25);
        _barDimCol = Cfg.dim(_acc, 0.24);
        var box = new Graphics.BoundingBox();
        box.addRectangle(locX.toNumber(), locY.toNumber(), width.toNumber(), height.toNumber());
        _bbox = box;
    }

    function getBoundingBox() as Graphics.BoundingBox {
        if (_bbox != null) {
            return _bbox as Graphics.BoundingBox;
        }
        var box = new Graphics.BoundingBox();
        box.addRectangle(locX.toNumber(), locY.toNumber(), width.toNumber(), height.toNumber());
        _bbox = box;
        return box;
    }

    private function setChamferPts(x as Number, y as Number, w as Number, h as Number, c as Number) as Void {
        var p0 = _pts[0]; p0[0] = (x + c).toFloat(); p0[1] = y.toFloat();
        var p1 = _pts[1]; p1[0] = (x + w - c).toFloat(); p1[1] = y.toFloat();
        var p2 = _pts[2]; p2[0] = (x + w).toFloat(); p2[1] = (y + c).toFloat();
        var p3 = _pts[3]; p3[0] = (x + w).toFloat(); p3[1] = (y + h - c).toFloat();
        var p4 = _pts[4]; p4[0] = (x + w - c).toFloat(); p4[1] = (y + h).toFloat();
        var p5 = _pts[5]; p5[0] = (x + c).toFloat(); p5[1] = (y + h).toFloat();
        var p6 = _pts[6]; p6[0] = x.toFloat(); p6[1] = (y + h - c).toFloat();
        var p7 = _pts[7]; p7[0] = x.toFloat(); p7[1] = (y + c).toFloat();
    }

    private function drawChamferOutline(dc as Dc) as Void {
        for (var i = 0; i < 8; i++) {
            var a = _pts[i];
            var b = _pts[(i + 1) % 8];
            dc.drawLine((a[0] as Float).toNumber(), (a[1] as Float).toNumber(),
                        (b[0] as Float).toNumber(), (b[1] as Float).toNumber());
        }
    }

    function draw(dc as Dc) as Void {
        var x = locX.toNumber();
        var y = locY.toNumber();
        var w = width.toNumber();
        var h = height.toNumber();
        if (w <= 0 || h <= 0) { return; }

        var fillCol = _fillCol;
        if (_variant == 3) {
            var rad = (_rad > 1) ? (_rad - 1) : _rad;
            dc.setColor(fillCol, CLEAR);
            dc.fillRoundedRectangle(x + 1, y + 1, w - 2, h - 2, rad);
            dc.setPenWidth(2);
            dc.setColor(_acc, CLEAR);
            dc.drawRoundedRectangle(x + 1, y + 1, w - 2, h - 2, rad);
        } else {
            var c = (_rad > 1) ? (_rad - 1) : _rad;
            if (c > h / 3) { c = h / 3; }
            setChamferPts(x + 1, y + 1, w - 2, h - 2, c);
            dc.setColor(fillCol, CLEAR);
            dc.fillPolygon(_pts as Array<Point2D>);
            dc.setPenWidth(2);
            dc.setColor(_acc, CLEAR);
            drawChamferOutline(dc);
        }

        // Top accent telemetry bevel glint
        var padTop = (_rad > 6) ? _rad : 6;
        if (w > padTop * 2 + 8) {
            dc.setPenWidth(1);
            dc.setColor(_specCol, CLEAR);
            dc.drawLine(x + padTop, y + 3, x + w - padTop, y + 3);
        }

        var mcx = x + w / 2;
        if (_variant == 1) {
            var midY = (_frac >= 0.0) ? (y + (h * 43) / 100) : (y + h / 2);
            dc.setColor(_lblColCapsule, CLEAR);
            dc.drawText(x + (w * 30) / 100, midY, _lblFont, _lbl, JUST);
            dc.setColor(_dataCol, CLEAR);
            dc.drawText(x + (w * 70) / 100, midY, _valFont, _val, JUST);
        } else {
            var valY = y + (h * 37) / 100;
            var lblY = y + (h * 71) / 100;
            dc.setColor(_dataCol, CLEAR);
            dc.drawText(mcx, valY, _valFont, _val, JUST);
            dc.setColor(_lblColCached, CLEAR);
            dc.drawText(mcx, lblY, _lblFont, _lbl, JUST);
        }

        if (_frac >= 0.0) {
            var pad = (w * 15) / 100;
            var barW = w - pad * 2;
            var barY = y + h - 6;
            if (barW > 12) {
                var segs = 6;
                var gap = 2;
                var segW = (barW - gap * (segs - 1)) / segs;
                if (segW < 3) { segW = 3; }
                var lit = (Cfg.clamp01(_frac) * segs + 0.45).toNumber();
                var sx = x + pad;
                for (var sIdx = 0; sIdx < segs; sIdx++) {
                    var sc = (sIdx < lit)
                        ? ((sIdx >= segs - 2) ? _acc : _secAcc)
                        : _barDimCol;
                    dc.setColor(sc, CLEAR);
                    dc.fillRectangle(sx, barY, segW, 3);
                    sx += segW + gap;
                }
            }
        }
    }
}
