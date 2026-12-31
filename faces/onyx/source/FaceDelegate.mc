import Toybox.Application.WatchFaceConfig;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Handles native fenix 8 Watch Face Editor callbacks (API 5.1.0) in edit mode
// and official Garmin Hold-to-Launch (WatchFaceDelegate.onPress -> Complications.exitTo)
// in normal watch face mode for Onyx.
class FaceDelegate extends WatchUi.WatchFaceDelegate {
    private var _view as FaceView;
    private var _editMode as Boolean;

    function initialize(view as FaceView, editMode as Boolean) {
        WatchFaceDelegate.initialize();
        _view = view;
        _editMode = editMode;
    }

    public function onWatchFaceConfigEdited(options as {
        :configId as $.Toybox.Application.WatchFaceConfig.Id,
        :type as WatchUi.WatchFaceConfigType?,
        :committed as $.Toybox.Lang.Boolean
    }) as Void {
        if (!(Toybox.Application has :WatchFaceConfig)) {
            return;
        }
        var id = options[:configId] as WatchFaceConfig.Id?;
        var editedType = options[:type] as WatchUi.WatchFaceConfigType?;
        var committed = options[:committed] as Boolean;
        _view.setConfigId(id);
        if (editedType == null) {
            _view.endComplicationEditing();
            return;
        }
        var settings = WatchFaceConfig.getSettings(id);
        if (settings == null) {
            return;
        }
        if (committed) {
            _view.applyWatchFaceConfig(settings, editedType);
        } else {
            _view.applyWatchFaceConfigPreview(settings, editedType);
        }
    }

    public function getComplicationDrawable(complication as WatchFaceConfig.ComplicationRef) as WatchUi.Drawable or WatchUi.ComplicationDrawableRef or Null {
        return _view.getHighlightDrawableRef(complication);
    }

    public function onTap(clickEvent as WatchUi.ClickEvent) as Boolean {
        if (!_editMode) {
            return false;
        }
        var coords = clickEvent.getCoordinates();
        if (coords.size() < 2) {
            return false;
        }
        var slotId = _view.hitTestSlot(coords[0] as Number, coords[1] as Number);
        if (slotId != null) {
            _view.setEditingSlot(slotId);
            try {
                setSelectedComplication(slotId);
                return true;
            } catch (e) {
                return false;
            }
        }
        return false;
    }

    public function onPress(clickEvent as WatchUi.ClickEvent) as Boolean {
        if (_editMode) {
            return false;
        }
        var coords = clickEvent.getCoordinates();
        if (coords.size() < 2) {
            return false;
        }
        var compId = _view.getComplicationIdAt(coords[0] as Number, coords[1] as Number);
        if (compId == null) {
            return false;
        }
        return launchComplication(compId);
    }

    public function launchComplication(compId as Complications.Id) as Boolean {
        if (!(Toybox has :Complications) || !(Complications has :exitTo)) {
            return false;
        }
        try {
            Complications.exitTo(compId);
            return true;
        } catch (e instanceof Complications.ComplicationNotFoundException) {
            return false;
        } catch (e instanceof System.AppNotInstalledException) {
            return false;
        } catch (e instanceof System.PreviousOperationNotCompleteException) {
            return false;
        } catch (e instanceof System.UnexpectedAppTypeException) {
            return false;
        } catch (e instanceof Lang.InvalidValueException) {
            return false;
        } catch (e) {
            return false;
        }
    }
}
