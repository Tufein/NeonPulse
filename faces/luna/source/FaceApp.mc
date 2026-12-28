import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class FaceApp extends Application.AppBase {
    private var _view as FaceView? = null;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new FaceView();
        _view = view;
        return [ view ];
    }

    function onStop(state as Dictionary?) as Void {
        if (_view != null) {
            _view.stopAnim();
        }
    }

    function onSettingsChanged() as Void {
        if (_view != null) {
            _view.refreshSettings();
        }
        WatchUi.requestUpdate();
    }
}
