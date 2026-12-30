#ifndef UTCinematicViewIncluded
#define UTCinematicViewIncluded

#undef OriginMapUnitTestMode

//! zinc
library UTCinematicView requires CinematicView, UnitTestFramwork {
    private gamespeed speed = null;
    private boolean fog = false;
    private boolean mask = false;
    private boolean dawn = false;
    private boolean locked = false;
    private boolean inMovie = false;
    private integer seed = 0;
    // 本端观测值只用于断言与日志，不影响演出、计时或清理。
    private integer failures = 0;
    private integer checks = 0;

    private function check(boolean ok, string label) {
        checks += 1;
        if (!ok) { failures += 1; }
        assert.Boolean(ok, "CinematicView " + label);
    }

    private function Test_Phase(string phase, boolean visible) {
        // 小地图子控件的可见标志在父界面隐藏后仍为真，直接检查电影面板。
        integer panel = DzFrameFindByName("CinematicPanel", 0);
        check(panel != 0 && DzFrameIsVisible(panel) == !visible, phase + " cinematic panel");
        check(GetGameSpeed() == speed && IsMapFlagSet(MAP_LOCK_SPEED) == locked, phase + " speed");
        check(IsFogEnabled() == fog && IsFogMaskEnabled() == mask && IsDawnDuskEnabled() == dawn, phase + " fog and dawn");
        check(bj_cineModeAlreadyIn == inMovie && bj_cineModeSavedSeed == seed, phase + " BJ state");
    }

    function onInit() {
        UnitTestAutoTimer(0.50, 1.00, function() {
            speed = GetGameSpeed();
            locked = IsMapFlagSet(MAP_LOCK_SPEED);
            fog = IsFogEnabled();
            mask = IsFogMaskEnabled();
            dawn = IsDawnDuskEnabled();
            inMovie = bj_cineModeAlreadyIn;
            seed = bj_cineModeSavedSeed;
            Test_Phase("before", true);
            SetCinematicView(true, GetPlayersAll());
        }, function() {
            Test_Phase("opening", false);
            SetCinematicView(false, bj_FORCE_PLAYER[0]);
        });
        UnitTestAutoTimer(2.50, 1.00, function() {
            Test_Phase("chooser", GetLocalPlayer() == Player(0));
            SetCinematicView(false, GetPlayersAll());
        }, function() {
            Test_Phase("finished", true);
            if (failures == 0 && checks == 16) {
                Trace("[UT_DONE] CinematicView assertions=" + I2S(checks) + " local=P" + I2S(GetConvertedPlayerId(GetLocalPlayer())));
            }
        });
    }
}
//! endzinc
#endif
