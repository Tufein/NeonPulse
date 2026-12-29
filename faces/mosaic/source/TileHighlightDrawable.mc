import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Dedicated Drawable returned to WatchFaceDelegate.getComplicationDrawable() so the
// native fenix 8 Watch Face Editor can animate/highlight the selected complication tile.
// Drawn in screen-aligned [0, 0] Dc coordinates per Garmin's WatchFaceDelegate contract.
class TileHighlightDrawable extends WatchUi.Drawable {
    private const JUST = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const CLEAR = Graphics.COLOR_TRANSPARENT;

    private var _rad as Number = 16;
    private var _variant as Number = 0;
    private var _val as String = "--";
    private var _lbl as String = "DATA";
    private var _frac as Float = -1.0;
    private var _acc as Number = Cfg.DEFAULT_ACCENT;
    private var _dataCol as Number = Cfg.DEFAULT_DATA;
    private var _valFont as FontType = Graphics.FONT_SMALL;
    private var _lblFont as FontType = Graphics.FONT_XTINY;

    function initialize() {
        Drawable.initialize({
            :identifier => "MosaicTileHighlight",
            :locX => 0,
            :locY => 0,
            :width => 96,
            :height => 64,
            :visible => true
        });
    }

    function configure(rect as Array<Number>, val as String, lbl as String, frac as Float,
                       acc as Number, dataCol as Number,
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
        _dataCol = dataCol;
        _valFont = valFont;
        _lblFont = lblFont;
    }

    function getBoundingBox() as Graphics.BoundingBox {
        var box = new Graphics.BoundingBox();
        box.addRectangle(locX.toNumber(), locY.toNumber(), width.toNumber(), height.toNumber());
        return box;
    }

    function draw(dc as Dc) as Void {
        var x = locX.toNumber();
        var y = locY.toNumber();
        var w = width.toNumber();
        var h = height.toNumber();
        if (w <= 0 || h <= 0) { return; }

        // Highlighted obsidian tile with luminous accent border inset by 1 px so the
        // 2 px stroke stays cleanly inside the ComplicationDrawableRef bounding box.
        var rad = (_rad > 1) ? (_rad - 1) : _rad;
        dc.setColor(Cfg.TILE_BG_ALT, CLEAR);
        dc.fillRoundedRectangle(x + 1, y + 1, w - 2, h - 2, rad);
        dc.setPenWidth(2);
        dc.setColor(_acc, CLEAR);
        dc.drawRoundedRectangle(x + 1, y + 1, w - 2, h - 2, rad);

        var mcx = x + w / 2;
        if (_variant == 1) {
            // Horizontal capsule layout
            dc.setColor(Cfg.MUTED_LABEL, CLEAR);
            dc.drawText(x + (w * 28) / 100, y + h / 2, _lblFont, _lbl, JUST);
            dc.setColor(_dataCol, CLEAR);
            dc.drawText(x + (w * 68) / 100, y + h / 2, _valFont, _val, JUST);
        } else {
            // Stacked card / subdial / pill layout
            var valY = y + (h * 38) / 100;
            var lblY = y + (h * 73) / 100;
            dc.setColor(_dataCol, CLEAR);
            dc.drawText(mcx, valY, _valFont, _val, JUST);
            dc.setColor(Cfg.MUTED_LABEL, CLEAR);
            dc.drawText(mcx, lblY, _lblFont, _lbl, JUST);
        }

        if (_frac >= 0.0) {
            var pad = (w * 18) / 100;
            var barW = w - pad * 2;
            var barY = y + h - 5;
            if (barW > 8) {
                dc.setColor(Cfg.dim(_acc, 0.25), CLEAR);
                dc.fillRoundedRectangle(x + pad, barY, barW, 3, 1);
                var fillW = (barW * Cfg.clamp01(_frac)).toNumber();
                if (fillW > 2) {
                    dc.setColor(_acc, CLEAR);
                    dc.fillRoundedRectangle(x + pad, barY, fillW, 3, 1);
                }
            }
        }
    }
}
