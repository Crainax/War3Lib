#ifndef CinematicViewIncluded
#define CinematicViewIncluded

//! zinc
library CinematicView {
    // 只切换指定玩家的过场表现。viewers 由调用方持有，临时玩家组须在同步域创建和释放。
    // 不接管游戏速度、战争迷雾、昼夜和随机种子，允许先恢复选难度的玩家，再恢复全员。
    public function SetCinematicView(boolean enabled, force viewers) {
        if (viewers == null || !IsPlayerInForce(GetLocalPlayer(), viewers)) {
            return;
        }

        if (enabled) {
            ClearTextMessages();
        }
        ShowInterface(!enabled, bj_CINEMODE_INTERFACEFADE);
        EnableUserControl(!enabled);
        EnableOcclusion(!enabled);
        if (enabled) {
            // 非 Immediate 的 BJ 在初始化阶段会启动共享计时器。
            SetCineModeVolumeGroupsImmediateBJ();
        } else {
            VolumeGroupReset();
            EndThematicMusic();
            CameraSetSmoothingFactor(0);
        }
    }
}
//! endzinc
#endif
