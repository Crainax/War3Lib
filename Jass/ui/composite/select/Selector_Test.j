#ifndef UTSelectorIncluded
#define UTSelectorIncluded

// 用原始地图测试
#undef OriginMapUnitTestMode

//! zinc

//自动生成的文件
library UTSelector requires Selector {

	private integer sessionClickCount = 0;
	private selectData sessionData = 0;
	private integer sessionOldToken = 0;

	function Init () {
		UnitTestAutoTimer(0.1, 2.0, function() {
			//start,这里是0.1秒后调用的内容
			InitTestUIRuler();
			}, function() {
			//end,这里是2秒后调用的内容
		});
		UnitTestAutoTimer(0.1, 2.0, function() {
			//assert.Boolean(true, "测试1");
			//selector.create()
		},null);
	}

	function TTestUTSelector1 (player p) {
		selectData sd; selector sel; integer i;

		// 创建selectData，设置5个选择项
		sd = selectData.create(p,20);
		if (sd == 0) {
			BJDebugMsg("|cFFFF0000【测试】|r selectData创建失败");
			return;
		}

		randSet.sequence(20);
		randSet.shuffle();
		for (1 <= i <= 20) {
			SaveInteger(HASH_SELECT,sd,i,randSet.next());
		}

		// 设置标题和按钮文字
		sd.title = "测试选择器";
		sd.btn1Text = "刷新";

		// 映射关系：图标文字 (返回选择项的名称)
		sd.reflectName(function ()  {
			selectData sd = GetSelectDataAsync();
			string names[];
			names[1] = "春眠不觉晓";
			names[2] = "处处闻啼鸟";
			names[3] = "夜来风雨声";
			names[4] = "花落知多少";
			names[5] = "白日依山尽";
			names[6] = "黄河入海流";
			names[7] = "欲穷千里目";
			names[8] = "更上一层楼";
			names[9] = "举头望明月";
			names[10] = "低头思故乡";
			names[11] = "床前明月光";
			names[12] = "疑是地上霜";
			names[13] = "孤帆远影碧空尽";
			names[14] = "唯见长江天际流";
			names[15] = "海上生明月";
			names[16] = "天涯共此时";
			names[17] = "春风又绿江南岸";
			names[18] = "明月何时照我还";
			names[19] = "红豆生南国";
			names[20] = "春来发几枝";
			CallbackSelectContent(names[LoadInteger(HASH_SELECT,sd,GetSelectPosAsync())]);
		});

		// 映射关系：图标 (返回选择项的图标路径)
		sd.reflectIcon(function ()  {
			selectData sd = GetSelectDataAsync();
			string icons[];
			icons[1] = "ReplaceableTextures\\CommandButtons\\BTNReturnGoods.blp";
			icons[2] = "ReplaceableTextures\\PassiveButtons\\PASBTNGnollCommandAura.blp";
			icons[3] = "ReplaceableTextures\\CommandButtons\\BTNAnimateDead.blp";
			icons[4] = "ReplaceableTextures\\PassiveButtons\\PASBTNThorns.blp";
			icons[5] = "ReplaceableTextures\\CommandButtons\\BTNAntiMagicShell.blp";
			icons[6] = "ReplaceableTextures\\PassiveButtons\\PASBTNTrueShot.blp";
			icons[7] = "ReplaceableTextures\\PassiveButtons\\PASBTNDevotion.blp";
			icons[8] = "ReplaceableTextures\\PassiveButtons\\PASBTNBrilliance.blp";
			icons[9] = "ReplaceableTextures\\CommandButtons\\BTNBloodLustOn.blp";
			icons[10] = "ReplaceableTextures\\CommandButtons\\BTNFireForTheCannon.blp";
			icons[11] = "ReplaceableTextures\\CommandButtons\\BTNBreathOfFrost.blp";
			icons[12] = "ReplaceableTextures\\PassiveButtons\\PASBTNBash.blp";
			icons[13] = "ReplaceableTextures\\CommandButtons\\BTNTheBlackArrowOnOff.blp";
			icons[14] = "ReplaceableTextures\\CommandButtons\\BTNBloodLustOn.blp";
			icons[15] = "ReplaceableTextures\\CommandButtons\\BTNBanish.blp";
			icons[16] = "ReplaceableTextures\\CommandButtons\\BTNBlizzard.blp";
			icons[17] = "ReplaceableTextures\\CommandButtons\\BTNCrushingWave.blp";
			icons[18] = "ReplaceableTextures\\CommandButtons\\BTNCrushingWave.blp";
			icons[19] = "ReplaceableTextures\\CommandButtons\\BTNCarrionSwarm.blp";
			icons[20] = "ReplaceableTextures\\CommandButtons\\BTNFrostBolt.blp";
			CallbackSelectContent(icons[LoadInteger(HASH_SELECT,sd,GetSelectPosAsync())]);
		});

		// 映射关系：shadow（布尔）
		sd.reflectShadow(function ()  {
			selectData sd = GetSelectDataAsync();
			integer pos = GetSelectPosAsync();
			// 示例：偶数位开启阴影，奇数位关闭
			CallbackSelectShadow(ModuloInteger(pos, 5) == 0);
		});

		// 映射关系：grow 流光（通过 CallbackSelectContent 返回 growdata 索引）
		sd.reflectGrow(function ()  {
			selectData sd = GetSelectDataAsync();
			integer pos = GetSelectPosAsync();
			integer idx;
			// 示例：前三个位置给不同流光，其余不设置（返回0）
			if (pos == 1) {
				idx = GIF_ICON_FLASH;
			} else if (pos == 2) {
				idx = GIF_ICON_FLASH; // 这里可替换为其它有效的 grow 常量
			} else if (pos == 3) {
				idx = GIF_ICON_FLASH; // 这里可替换为其它有效的 grow 常量
			} else {
				idx = 0;
			}
			CallbackSelectContent(I2S(idx));
		});

		// 注册按钮进入事件
		sd.registerEnter(function ()  {
			selectData sd = GetSelectDataAsync();
			integer pos =  GetSelectPosAsync();
			BJDebugMsg("|cFF00FFFF【进入】|r 鼠标进入选择项" + I2S(sd) + " " + I2S(LoadInteger(HASH_SELECT,sd,pos)));
		});

		// 注册按钮离开事件
		sd.registerLeave(function ()  {
			selectData sd = GetSelectDataAsync();
			integer pos =  GetSelectPosAsync();
			BJDebugMsg("|cFF00FFFF【离开】|r 鼠标离开选择项" + I2S(sd) + " " + I2S(LoadInteger(HASH_SELECT,sd,pos)));
		});

		// 注册按钮点击事件
		sd.registerClick(function ()  {
			selectData sd = GetSelectData();
			integer pos =  GetSelectPos();
			BJDebugMsg("|cFFFFFF00【点击】|r 点击了选择项" + I2S(sd) + " " + I2S(LoadInteger(HASH_SELECT,sd,pos)));
			sd.destroy();
		});

		// 注册关闭事件
		sd.registerClose(function ()  {
			GetSelectData().destroy();
		});

		// 注册按钮1事件
		sd.registerBtn1(function ()  {
			integer i;
			selectData sd = GetSelectData();
			selector sel;
			randSet.sequence(20);
			randSet.shuffle();
			for (1 <= i <= 20) {
				SaveInteger(HASH_SELECT,sd,i,randSet.next());
			}

			sd.destroyBtn1(); //销毁事件

			sd.uiSelector.showAllGIF(growdata[GIF_ICON_FLASH]);

			BJDebugMsg("刷新了");
		});

		// 注册创建失败事件
		sd.registerFail(function ()  {
			selectData sd = GetSelectData();
			BJDebugMsg("|cFFFF0000【失败】|r 选择器创建失败！selectData ID: " + I2S(sd));
			sd.destroy();
		});

		// 创建selector实例
		sel = selector.create(p, sd);

		BJDebugMsg("|cFF00FF00【测试】|r 选择器创建成功！");
		BJDebugMsg("|cFF00FF00【测试】|r 玩家: " + GetPlayerName(p));
		BJDebugMsg("|cFF00FF00【测试】|r 选择项数量: 5");

		// 清理局部变量
		p = null;
	}
	// 验证 selectData ID 被复用后，旧延迟包不能命中新会话。
	function TTestUTSelector2 (player p) {
		selectData oldData; selectData newData;
		integer oldId; integer newToken;

		oldData = selectData.create(p, 1);
		oldId = oldData;
		sessionOldToken = oldData.getSessionToken();
		oldData.destroy();

		newData = selectData.create(p, 1);
		newToken = newData.getSessionToken();
		sessionData = newData;
		sessionClickCount = 0;
		newData.registerClick(function () {
			sessionClickCount += 1;
		});

		assert.Integer(newData, oldId, "selectData 应复用刚释放的 ID");
		assert.Boolean(newToken != sessionOldToken, "复用 ID 必须分配新的 session token");

		if (GetLocalPlayer() == p) {
			syncBus.DzSyncDataEx("Select", "D,"+I2S(newData)+","+I2S(sessionOldToken)+",1");
		}
		UnitTestAutoTimer(0.3, 0.3, function() {
			assert.Integer(sessionClickCount, 0, "旧 session token 的延迟包不得命中新 selectData");
			if (GetLocalPlayer() == sessionData.owner) {
				syncBus.DzSyncDataEx("Select", "D,"+I2S(sessionData)+","+I2S(sessionData.getSessionToken())+",1");
			}
		}, function() {
			assert.Integer(sessionClickCount, 1, "当前 session token 的延迟包应正常触发一次");
			if (sessionData.isExist()) {
				sessionData.destroy();
			}
			sessionData = 0;
			sessionOldToken = 0;
		});
		p = null;
	}
	function TTestUTSelector3 (player p) {}
	function TTestUTSelector4 (player p) {}
	function TTestUTSelector5 (player p) {}
	function TTestUTSelector6 (player p) {}
	function TTestUTSelector7 (player p) {}
	function TTestUTSelector8 (player p) {}
	function TTestUTSelector9 (player p) {}
	function TTestUTSelector10 (player p) {}
	function TTestActUTSelector1 (string str) {
		player  p	 = GetTriggerPlayer();
		integer index = GetConvertedPlayerId(p);
		integer i,	 num = 0, len = StringLength(str); //获取范围式数字
		string  paramS [];							   //所有参数S
		integer paramI [];							   //所有参数I
		real	paramR [];							   //所有参数R
		for (0 <= i <= len - 1) {
			if (SubString(str,i,i+1) == " ") {
				paramS[num]= SubString(str,0,i);
				paramI[num]= S2I(paramS[num]);
				paramR[num]= S2R(paramS[num]);
				num = num + 1;
				str = SubString(str,i + 1,len);
				len = StringLength(str);
				i = -1;
			}
		}
		paramS[num]= str;
		paramI[num]= S2I(paramS[num]);
		paramR[num]= S2R(paramS[num]);
		num = num + 1;

		if (paramS[0] == "a") {

		} else if (paramS[0] == "b") {

		}

		p = null;
	}

// 自动验收分页、边界与提示归属。
#ifdef SELECTOR_V2_ACCEPTANCE
    private selector verifiedView = 0;
    private selectData fixture = 0;
    private integer calls1 = 0;
    private integer calls2 = 0;
    private integer calls3 = 0;
    private integer closeCalls = 0;
    private boolean opened = false;

    // 检查面板开关只在本地回调，并且销毁通知仍能借用原按钮。
    private function onPanel(boolean visible) {
        if (GetLocalPlayer() != Player(0) || GetSelectPanelFrameAsync() == 0 ||
            GetSelectPanelFrameAsync() != verifiedView.getPanelButtonFrame()) {Trace("FAIL: panel callback anchor");}
        opened = visible;
    }

    // 依据实际命中框宽度、缩放和拖动中心检查从左到右的每个槽位。
    private function checkRow(integer count) {
        selector v = verifiedView;
        integer i;
        integer hit;
        integer visibleIndex = 0;
        real width;
        real expected;
        real center;
        if (GetLocalPlayer() != Player(0) || !v.isExist()) {return;}
        center = DzFrameGetPointX(v.getMainFrame(), ANCHOR_CENTER);
        for (0 <= i <= 3) {
            if (i == 0) {hit = v.getPanelButtonFrame();}
            else if (i == 1) {hit = v.testHoverFrame(-3);}
            else if (i == 2) {hit = v.testHoverFrame(-5);}
            else {hit = v.testHoverFrame(-6);}
            if (hit == 0 || DzFrameGetParent(hit) != v.getMainFrame()) {Trace("FAIL: action parent"); return;}
            if (i == 0 || (i == 1 && count >= 2) || (i == 2 && count == 4) || (i == 3 && count >= 3)) {
                width = DzFrameGetRealWidth(hit);
                expected = (visibleIndex - (count - 1) * 0.5) * (width + 0.008 * GetResizeRate());
                visibleIndex += 1;
                if (!DzFrameIsVisible(hit) || width <= 0 || RAbsBJ(expected) + width * 0.5 > DzFrameGetRealWidth(v.getMainFrame()) * 0.5 ||
                    RAbsBJ(DzFrameGetPointX(hit, ANCHOR_BOTTOM) - expected) > 0.001 ||
                    RAbsBJ(DzFrameGetPointY(hit, ANCHOR_BOTTOM) - 12.0/1800.0) > 0.001 ||
                    RAbsBJ(frameCoordinates.centerRealCoordinate(hit, true) - center - expected) > 0.001) {
                    Trace("FAIL: action layout count=" + I2S(count) + " index=" + I2S(i));
                    return;
                }
            } else if (DzFrameIsVisible(hit)) {Trace("FAIL: removed action visible"); return;}
        }
        Trace("PASS: centered action row count=" + I2S(count) + " center=" + R2S(center));
    }

    // 只调用游戏内原生点击；拖动使用与硬件事件相同的面板坐标入口。
    private function dragAndAdvance() {
        selector v = verifiedView;
        integer drag;
        real x; real y;
        if (GetLocalPlayer() != Player(0) || !v.isExist()) {return;}
        if (DzFrameGetParent(v.getMainFrame()) != DzGetGameUI()) {Trace("FAIL: ordinary selector parent");}
        checkRow(4);
        drag = v.testHoverFrame(-4);
        x = hardware.getMouseX();
        y = hardware.getMouseY();
        uiDragger.begin(drag);
        uiDragger.moveMouse(x + 0.03, y + 0.08);
        uiDragger.releaseMouse();
        if (RAbsBJ(DzFrameGetPointX(v.getMainFrame(), ANCHOR_CENTER) - 0.43) > 0.001) {
            Trace("FAIL: drag position " + R2S(DzFrameGetPointX(v.getMainFrame(), ANCHOR_CENTER)));
        }
        checkRow(4);
        DzClickFrame(v.testHoverFrame(-2));
        // 若实际指针处于拖拽可达区域，将左箭头移到它下方，下一帧记录原生焦点。
        if (x >= 0.15 && x <= 0.49 && y >= 0.25 && y <= 0.50) {
            uiDragger.begin(drag);
            uiDragger.moveMouse(x + x + 0.145 * GetResizeRate() - 0.43, y + y - 0.33);
            uiDragger.releaseMouse();
        }
    }
    // 连续释放后再并存两个反馈实例，编号必须保持独立。
    private function verifyFeedbackRelease(integer frame) {
        uiButtonPressFx first = uiButtonPressFx.bind(frame, 0, 1.0, null, false);
        uiButtonPressFx second;
        first.setEnabled(false);
        first.testStep(true, true);
        if (first.scale != 1.0 || first.weight != 0.0) {Trace("FAIL: disabled button animated");}
        first.setEnabled(true);
        first.testStep(true, true);
        if (first.scale >= 1.0 || first.weight <= 0.0) {Trace("FAIL: feedback did not resume");}
        first.destroy();
        first.destroy();
        first = uiButtonPressFx.bind(frame, 0, 1.0, null, false);
        second = uiButtonPressFx.bind(frame, 0, 1.0, null, false);
        if (first == second) {Trace("FAIL: duplicate feedback allocation"); return;}
        first.destroy(); second.destroy();
        Trace("PASS: repeated feedback destruction preserves independent allocations");
    }
    // 四按钮覆盖面板、三种同步包和超宽时的等比收窄。
    private function openSelectorFixture() {
        selectData sd = selectData.create(Player(0), 13);
        sd.title = "分页选择验收";
        fixture = sd;
        sd.cardPanelText = "合成选项";
        sd.cardPanel = cardPanelEvent.onPanel;
        sd.btn1Text = "查看详情";
        sd.btn2Text = "刷新选项";
        sd.btn3Text = "全部重选";
        sd.registerBtn1(function() {if (GetSelectData() == fixture) {calls1 += 1;}});
        sd.registerBtn2(function() {if (GetSelectData() == fixture) {calls2 += 1;}});
        sd.registerBtn3(function() {if (GetSelectData() == fixture) {calls3 += 1;}});
        sd.registerClose(function() {if (GetSelectData() == fixture) {closeCalls += 1;}});
        sd.reflectIcon(function() {CallbackSelectContent("ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn.blp");});
        sd.reflectName(function() {CallbackSelectContent("远征的月泉护符");});
        sd.registerLeave(function SelectHideTooltipAsync);
        verifiedView = selector.create(Player(0), sd);
    }
    // 原生几何在渲染提交后读取。
    private function verifySelector() {
        selector v = verifiedView;
        real height;
        integer i;
        integer hit;
        fixture.setTitle("剩余 9 秒");
        assert.String(fixture.title, "剩余 9 秒", "同步更新标题");
        if (GetLocalPlayer() == Player(0)) {
            if (!v.isExist() || v.getMainFrame() == 0) {Trace("FAIL: selector frame");}
            else {
                hit = v.testHoverFrame(1);
                assert.Integer(fixture.getLocalViewFrame(), v.getMainFrame(), "分页窗口根帧");
                assert.Integer(fixture.getLocalPanelButtonFrame(), v.getPanelButtonFrame(), "分页面板锚点");
                tipUI.showTitle(hit, "悬停");
                fixture.refreshLocalTitle();
                assert.String(v.testTitleText(), "剩余 9 秒(第2/2页)", "轻量刷新保留页码");
                assert.Boolean(tipUI.owns(hit), "标题刷新保留提示");
                fixture.notifyHoverAsync(13, hit, false);
                assert.Boolean(!tipUI.owns(hit), "通用回调清理当前提示");
                tipUI.showTitle(hit, "外部提示");
                fixture.notifyHoverAsync(13, v.getMainFrame(), false);
                assert.Boolean(tipUI.owns(hit), "迟到的 leave 不撤销新提示");
                tipUI.hideByOwner(hit);
                fixture.refreshLocalView();
                height = DzFrameGetRealHeight(v.getMainFrame());
                if (RAbsBJ(height - 0.19) > 0.001) {Trace("FAIL: selector height " + R2S(height));}
                else {
                    verifyFeedbackRelease(v.testHoverFrame(1));
                    for (-3 <= i <= 12) {
                        if (DzFrameGetParent(v.testHoverFrame(i)) != v.getMainFrame()) {Trace("FAIL: hit frame scales with face " + I2S(i));}
                    }
                    if (DzFrameIsVisible(v.testHoverFrame(2))) {Trace("FAIL: hidden slot remains clickable");}
                    if (!DzFrameGetEnable(v.testHoverFrame(-1)) || !DzFrameGetEnable(v.testHoverFrame(-2))) {Trace("FAIL: disabled native page hit");}
                    Trace("Selector pointer " + R2S(hardware.getMouseX()) + "," + R2S(hardware.getMouseY()) + " focus=" + I2S(DzGetMouseFocus()) + " prev=" + I2S(v.testHoverFrame(-1)));
                    if (uiHashTable(v.testHoverFrame(1)).eventdata.get2() != 13) {Trace("FAIL: native next click");}
                    DzClickFrame(v.testHoverFrame(-2));
                }
            }
        } else if (v != 0) {Trace("FAIL: selector non-owner received view");}
        else {Trace("PASS: selector non-owner has no view");}
    }
    // DzClickFrame 在后续帧派发，不在调用栈内读取结果。
    private function goBack() {
        selector v = verifiedView;
        integer prev;
        uiEvent enter;
        if (GetLocalPlayer() != Player(0) || !v.isExist()) {return;}
        if (uiHashTable(v.testHoverFrame(1)).eventdata.get2() != 13) {Trace("FAIL: final page wrapped");}
        prev = v.testHoverFrame(-1);
        enter = LoadInteger(HASH_UI, prev, HASH_KEY_UI_SIMPLE_EVENT_ENTER);
        if (enter != 0) {enter.evaluate(prev);}
        if (!tipUI.owns(prev)) {Trace("FAIL: prev hover owner");}
        DzClickFrame(prev);
    }
    private function checkBack() {
        selector v = verifiedView;
        if (GetLocalPlayer() != Player(0) || !v.isExist()) {return;}
        if (uiHashTable(v.testHoverFrame(1)).eventdata.get2() != 1) {Trace("FAIL: native prev click after drag");}
        else if (!DzFrameIsVisible(v.testHoverFrame(12))) {Trace("FAIL: last slot not restored");}
        else {Trace("PASS: native next and prev after drag");}
        DzClickFrame(v.testHoverFrame(-1));
    }
    // 第一页不向前回绕，展开面板后等待原生点击回调。
    private function checkFirst() {
        selector v = verifiedView;
        if (GetLocalPlayer() == Player(0) && v.isExist()) {
            if (uiHashTable(v.testHoverFrame(1)).eventdata.get2() != 1) {Trace("FAIL: first page wrapped");}
            else {Trace("PASS: selector owner frame, refresh, panel height and page boundaries");}
        }
        if (GetLocalPlayer() == Player(0) && v.isExist()) {DzClickFrame(v.getPanelButtonFrame());}
    }

    // 逐帧点击，各端在 SyncBus 延迟派发之后核对执行次数。
    private function clickFirstAction() {
        if (GetLocalPlayer() != Player(0)) {return;}
        if (!opened || verifiedView.testPanelText() != "合成选项>>" || GetSelectPanelFrameAsync() != 0) {Trace("FAIL: panel local state");}
        ClearTextMessages();
        Trace("[SELECTOR_READY] four");
        DzClickFrame(verifiedView.testHoverFrame(-3));
    }

    // 全端移除回调，确认剩余项逐次居中且空缺项不能点击。
    private function checkActions() {
        if (calls1 != 1 || calls2 != 1 || calls3 != 1 || closeCalls != 1) {
            Trace("FAIL: selector F/G/H/C " + I2S(calls1) + "/" + I2S(calls2) + "/" + I2S(calls3) + "/" + I2S(closeCalls));
        } else {Trace("PASS: selector F/G/H/C once on each client");}
        fixture.destroyBtn2(); // 先移除中间按钮，按钮3必须向左补位。
        checkRow(3);
        fixture.destroyBtn3();
        checkRow(2);
        fixture.destroyBtn1();
        checkRow(1);
        fixture.destroy();
        if (opened || verifiedView.isExist()) {Trace("FAIL: selector panel not released");}
    }

    // 在提示框等共享资源预热后，完整创建和销毁一次检查净增量。
    private function checkRelease() {
        integer frames = uiId.getActiveCount();
        integer drags = uiDragger.size;
        integer sizes = resizer.size;
        integer points = rePointer.size;
        openSelectorFixture();
        fixture.destroy();
        if (uiId.getActiveCount() != frames || uiDragger.size != drags || resizer.size != sizes || rePointer.size != points ||
            fixture.isExist() || verifiedView.isExist()) {Trace("FAIL: selector frame or binding leak");}
        else {Trace("PASS: selector released frames, drag, size and point bindings");}
        verifiedView = 0;
        fixture = 0;
        Trace("[UT_DONE] selector_v2");
    }
#endif
	function onInit () {
		//在游戏开始0.0秒后再调用
		trigger tr = CreateTrigger();
		TriggerRegisterTimerEventSingle(tr,0.5);
		TriggerAddCondition(tr,Condition(function (){
			BJDebugMsg("[Selector] 单元测试已加载");
			Init();
			DestroyTrigger(GetTriggeringTrigger());
		}));
		tr = null;
// 进入游戏后启动本组断言。
#ifdef SELECTOR_V2_ACCEPTANCE
        UnitTestAutoTimer(2.0,0.5,function openSelectorFixture,function dragAndAdvance);
        UnitTestAutoTimer(2.9,0.4,function verifySelector,function goBack);
        UnitTestAutoTimer(3.7,0.4,function checkBack,function checkFirst);
        UnitTestAutoTimer(4.6,0.4,function clickFirstAction,function() {
            if (GetLocalPlayer() == Player(0)) {DzClickFrame(verifiedView.testHoverFrame(-5));}
        });
        UnitTestAutoTimer(5.4,0.4,function() {
            if (GetLocalPlayer() == Player(0)) {DzClickFrame(verifiedView.testHoverFrame(-6));}
        },function() {
            if (GetLocalPlayer() == Player(0)) {DzClickFrame(verifiedView.testHoverFrame(0));}
        });
        UnitTestAutoTimer(7.0,0.4,function checkActions,function checkRelease);
#endif

		UnitTestRegisterChatEvent(function () {
			string str = GetEventPlayerChatString();
			integer i = 1;

			if (SubStringBJ(str,1,1) == "-") {
				TTestActUTSelector1(SubStringBJ(str,2,StringLength(str)));
				return;
			}
			if (str == "s1") TTestUTSelector1(GetTriggerPlayer());
			else if(str == "s2") TTestUTSelector2(GetTriggerPlayer());
			else if(str == "s3") TTestUTSelector3(GetTriggerPlayer());
			else if(str == "s4") TTestUTSelector4(GetTriggerPlayer());
			else if(str == "s5") TTestUTSelector5(GetTriggerPlayer());
			else if(str == "s6") TTestUTSelector6(GetTriggerPlayer());
			else if(str == "s7") TTestUTSelector7(GetTriggerPlayer());
			else if(str == "s8") TTestUTSelector8(GetTriggerPlayer());
			else if(str == "s9") TTestUTSelector9(GetTriggerPlayer());
			else if(str == "s10") TTestUTSelector10(GetTriggerPlayer());
		});

	}

}
//! endzinc

#endif
