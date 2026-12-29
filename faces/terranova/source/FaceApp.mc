import Toybox.Application;
import Toybox.Application.WatchFaceConfig;
import Toybox.Lang;
import Toybox.WatchUi;

// Terranova AppBase: detects native Watch Face Editor launch and saved configId,
// supplies FaceDelegate in both normal mode (Hold to Launch) and edit mode
// (on-watch configuration), and cleans up timers + complication subscriptions in onStop().
class FaceApp extends Application.AppBase {
    private var _editMode as Boolean = false;
    private var _configId as WatchFaceConfig.Id? = null;
    private var _view as FaceView? = null;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        if (state != null) {
            var editorFlag = state[:launchedFromWatchFaceSettingsEditor];
            if ((editorFlag instanceof Boolean) && editorFlag) {
                _editMode = true;
            }
            if (Toybox.Application has :WatchFaceConfig) {
                var cfgId = state[:configId];
                if (cfgId instanceof WatchFaceConfig.Id) {
                    _configId = cfgId;
                }
            }
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new FaceView(_editMode, _configId);
        _view = view;
        if (WatchUi has :WatchFaceDelegate) {
            return [ view, new FaceDelegate(view, _editMode) ];
        }
        return [ view ];
    }

    function onStop(state as Dictionary?) as Void {
        if (_view != null) {
            _view.cleanup();
        }
    }

    function onSettingsChanged() as Void {
        if (_view != null) {
            _view.refreshAppSettings();
        }
        WatchUi.requestUpdate();
    }
}
