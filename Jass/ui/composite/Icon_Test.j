#ifndef UTIconIncluded
#define UTIconIncluded

/*===========================================================================
* Icon组件单元测试
*
* 功能说明:
* - 测试Icon组件的基本功能
* - 包括创建、显示、角落文字、流光效果、暗遮罩等
* - 提供交互式的测试命令
*
* 测试指令:
* s1 - 创建/销毁基础图标
* -text <string> - 设置角落文字,如: -text 测试
* s3 - 开启/关闭流光效果
* s4 - 开启/关闭暗遮罩
* s5 - 测试点击事件
* s7 - 显示/隐藏图标
* s8 - 开启自动尺寸
* s9 - 循环切换右下角文字大小(2-5)
* -destroy - 销毁图标
* -size(x,y) - 设置图标大小,如: -size 0.04 0.04
* -cornersize <size> - 设置右下角文字大小,如: -cornersize 3
* -cornerpadding <padding> - 设置角落文字内边距,如: -cornerpadding 0.005
* -topright <text> <size> - 设置右上角文字,如: -topright 新 3
*
* 使用方法:
* 1. 首先使用s1创建基础图标
* 2. 然后可以使用其他指令测试各项功能
* 3. 完成后使用s1或-destroy销毁图标
*===========================================================================*/

// 用原始地图测试
#undef OriginMapUnitTestMode

//! zinc

//自动生成的文件
library UTIcon requires Icon {

	private icon testIcon1 = 0;
	private boolean isTest1Active = false;
	private boolean isTest3Active = false;
	private boolean isTest4Active = false;
	private boolean isTest7Active = false;
	private integer currentTextSize = 2;

	// 基础图标创建和显示测试
	function TTestUTIcon1 (player p) {
		if (!isTest1Active) {
			testIcon1 = icon.create(DzGetGameUI())
				.setSize(0.07, 0.07) //这
				.setTexture("ReplaceableTextures\\CommandButtons\\BTNChainLightning.blp")
				.setPoint(ANCHOR_CENTER, DzGetGameUI(), ANCHOR_CENTER, 0, 0)
				.show(true);

			BJDebugMsg("基础图标已创建 - 输入s1可关闭");
			isTest1Active = true;
		} else {
			testIcon1.destroy();
			testIcon1 = 0;
			isTest1Active = false;
			BJDebugMsg("基础图标已关闭");
		}
	}

	// 流光效果测试
	function TTestUTIcon3 (player p) {
		if (!testIcon1.isExist()) {
			BJDebugMsg("请先使用s1创建基础图标");
			return;
		}

		if (!isTest3Active) {
			testIcon1.grow( growdata[ICONGROW_2]);
			isTest3Active = true;
			BJDebugMsg("流光效果已开启 - 输入s3可关闭");
		} else {
			testIcon1.unGrow();
			isTest3Active = false;
			BJDebugMsg("流光效果已关闭");
		}
	}

	// 暗遮罩测试
	function TTestUTIcon4 (player p) {
		if (!testIcon1.isExist()) {
			BJDebugMsg("请先使用s1创建基础图标");
			return;
		}

		if (!isTest4Active) {
			testIcon1.setShadow(true);
			isTest4Active = true;
			BJDebugMsg("暗遮罩已开启 - 输入s4可关闭");
		} else {
			testIcon1.setShadow(false);
			isTest4Active = false;
			BJDebugMsg("暗遮罩已关闭");
		}
	}

	// 点击事件测试
	function TTestUTIcon5 (player p) {
		uiBtn btn;
		if (!testIcon1.isExist()) {
			BJDebugMsg("请先使用s1创建基础图标");
			return;
		}

		btn = testIcon1.getClickBtn()
			.spEnter(function(integer frame) {
				integer data = uiHashTable(frame).eventdata.get();
				BJDebugMsg("enter:"+I2S(data));
			})
			.spLeave(function(integer frame) {
				integer data = uiHashTable(frame).eventdata.get();
				BJDebugMsg("leave:"+I2S(data));
			})
			.spClick(function(integer frame) {
				integer data = uiHashTable(frame).eventdata.get();
				BJDebugMsg("click:"+I2S(data));
			})
			.spRightClick(function(integer frame) {
				integer data = uiHashTable(frame).eventdata.get();
				BJDebugMsg("RightClick:"+I2S(data));
			});
		uiHashTable(btn.ui).eventdata.bind(8174);
		BJDebugMsg("事件已绑定 - 请点击图标测试");
	}

	// 显示/隐藏测试(both生效)
	function TTestUTIcon7 (player p) {
		if (!testIcon1.isExist()) {
			BJDebugMsg("请先使用s1创建基础图标");
			return;
		}

		if (!isTest7Active) {
			testIcon1.show(false);
			isTest7Active = true;
			BJDebugMsg("图标已隐藏 - 输入s7可显示");
		} else {
			testIcon1.show(true);
			isTest7Active = false;
			BJDebugMsg("图标已显示");
		}
	}

	// 大小调整测试(both生效)
	function TTestUTIcon8 (player p) {
		if (!testIcon1.isExist()) {
			BJDebugMsg("请先使用s1创建基础图标");
			return;
		}

		testIcon1.enableResize();
		BJDebugMsg("大小调整已开启");
	}

	// 右下角文字大小测试
	function TTestUTIcon9 (player p) {
		if (!testIcon1.isExist()) {
			BJDebugMsg("请先使用s1创建基础图标");
			return;
		}

		// 循环切换文字大小 2->3->4->5->2
		currentTextSize = currentTextSize + 1;
		if (currentTextSize > 5) {
			currentTextSize = 2;
		}

		testIcon1.setCornerTextSize(currentTextSize);
		testIcon1.setCornerText("99"); // 确保有文字显示
		BJDebugMsg("右下角文字大小已设置为: " + I2S(currentTextSize));
	}

	// 独立 padding 测试: 0.035图标,右上角padding=0.001,右下角padding=0.0015
	function TTestUTIcon11 (player p) {
		if (testIcon1.isExist()) {
			testIcon1.destroy();
			testIcon1 = 0;
			isTest1Active = false;
		}
		testIcon1 = icon.create(DzGetGameUI())
			.setSize(0.035, 0.035)
			.setTexture("ReplaceableTextures\\CommandButtons\\BTNChainLightning.blp")
			.setPoint(ANCHOR_CENTER, DzGetGameUI(), ANCHOR_CENTER, 0, 0)
			.setCornerPadding(0.0015)
			.setTopRightPadding(0.001)
			.setCornerText("99")
			.setTopRightText("新", 2)
			.show(true);
		isTest1Active = true;
		BJDebugMsg("已创建 0.035 icon：右下角padding=0.0015, 右上角padding=0.001");
	}
	function TTestActUTIcon1 (string str) {
		player  p	 = GetTriggerPlayer();
		integer index = GetConvertedPlayerId(p);
		integer i,	 num = 0, len = StringLength(str); //获取范围式数字
		string  paramS [];							   //所有参数S
		integer paramI [];							   //所有参数I
		real	paramR [];							   //所有参数R

		// 处理destroy命令
		if (str == "destroy") {
			if (testIcon1.isExist()) {
				testIcon1.destroy();
				testIcon1 = 0;
				isTest1Active = false;
				BJDebugMsg("图标已销毁");
			} else {
				BJDebugMsg("没有可销毁的图标");
			}
			p = null;
			return;
		}

		// 解析参数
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

		// 处理size命令
		if (paramS[0] == "size") {
			if (!testIcon1.isExist()) {
				BJDebugMsg("请先使用s1创建基础图标");
				p = null;
				return;
			}

			if (num < 3) {
				BJDebugMsg("参数不足,请使用格式: -size x y");
				BJDebugMsg("例如: -size 0.04 0.04");
				p = null;
				return;
			}

			testIcon1.setSize(paramR[1], paramR[2]);
			BJDebugMsg("图标大小已设置为: " + R2S(paramR[1]) + " x " + R2S(paramR[2]));
			p = null;
			return;
		}

		// 处理text命令
		if (paramS[0] == "text") {
			if (!testIcon1.isExist()) {
				BJDebugMsg("请先使用s1创建基础图标");
				p = null;
				return;
			}

			if (num < 2) {
				BJDebugMsg("参数不足,请使用格式: -text <string>");
				BJDebugMsg("例如: -text 测试 或 -text null删除文字");
				p = null;
				return;
			}

			if (paramS[1] == "null") {
				testIcon1.setCornerText(null);
				BJDebugMsg("角落文字已删除");
			} else {
				testIcon1.setCornerText(paramS[1]);
				BJDebugMsg("角落文字已设置为: " + paramS[1]);
			}
			p = null;
			return;
		}

		// 处理cornersize命令
		if (paramS[0] == "cornersize") {
			if (!testIcon1.isExist()) {
				BJDebugMsg("请先使用s1创建基础图标");
				p = null;
				return;
			}

			if (num < 2) {
				BJDebugMsg("参数不足,请使用格式: -cornersize <size>");
				BJDebugMsg("例如: -cornersize 3");
				p = null;
				return;
			}

			testIcon1.setCornerTextSize(paramI[1]);
			testIcon1.setCornerText("99"); // 确保有文字显示
			BJDebugMsg("右下角文字大小已设置为: " + I2S(paramI[1]));
			p = null;
			return;
		}

		// 处理cornerpadding命令
		if (paramS[0] == "cornerpadding") {
			if (!testIcon1.isExist()) {
				BJDebugMsg("请先使用s1创建基础图标");
				p = null;
				return;
			}

			if (num < 2) {
				BJDebugMsg("参数不足,请使用格式: -cornerpadding <padding>");
				BJDebugMsg("例如: -cornerpadding 0.005");
				p = null;
				return;
			}

			testIcon1.setCornerPadding(paramR[1]);
			testIcon1.setCornerText("99"); // 确保有文字显示以查看效果
			BJDebugMsg("右下角文字内边距已设置为: " + R2S(paramR[1]));
			p = null;
			return;
		}

		// 处理toprightpadding命令
		if (paramS[0] == "toprightpadding") {
			if (!testIcon1.isExist()) {
				BJDebugMsg("请先使用s1创建基础图标");
				p = null;
				return;
			}

			if (num < 2) {
				BJDebugMsg("参数不足,请使用格式: -toprightpadding <padding>");
				BJDebugMsg("例如: -toprightpadding 0.001");
				p = null;
				return;
			}

			testIcon1.setTopRightPadding(paramR[1]);
			testIcon1.setTopRightText("新", 2); // 确保有文字显示以查看效果
			BJDebugMsg("右上角文字内边距已设置为: " + R2S(paramR[1]));
			p = null;
			return;
		}

		// 处理topright命令
		if (paramS[0] == "topright") {
			if (!testIcon1.isExist()) {
				BJDebugMsg("请先使用s1创建基础图标");
				p = null;
				return;
			}

			if (num < 3) {
				BJDebugMsg("参数不足,请使用格式: -topright <text> <size>");
				BJDebugMsg("例如: -topright 新 3 或 -topright null 0 删除");
				p = null;
				return;
			}

			if (paramS[1] == "null") {
				testIcon1.setTopRightText(null, 0);
				BJDebugMsg("右上角文字已删除");
			} else {
				testIcon1.setTopRightText(paramS[1], paramI[2]);
				BJDebugMsg("右上角文字已设置为: " + paramS[1] + ", 大小: " + I2S(paramI[2]));
			}
			p = null;
			return;
		}

		p = null;
	}

#ifdef ICON_PRESS_ACCEPTANCE
    // 验证已有按钮与自适应锚点迁移，尤其是先定位、后启用时的销毁与复用。
    private function verifyIconPress() {
        icon view;
        integer hit;
        integer face;
        uiButtonPressFx fx;
        integer points = rePointer.size;
        integer sizes = resizer.size;
        if (GetLocalPlayer() == Player(0)) {
            view = icon.create(DzGetGameUI()).enableResize().setSize(0.035, 0.035)
                .exRePoint(ANCHOR_TOPRIGHT, DzGetGameUI(), ANCHOR_TOPRIGHT, -0.1, -0.1);
            if (view.clickBtn != 0 || view.getPressFx() != 0) {Trace("FAIL: plain icon allocated press");}
            face = view.mainImage.ui;
            hit = view.getClickBtn().ui;
            view.setCornerText("59秒").setTopRightText("Lv.3", 1).grow(growdata[ICONGROW_2]).show(true).enablePressFx();
            if (DzFrameGetParent(view.glowImage.ui) != face || DzFrameGetParent(view.cornerShade.ui) != face ||
                DzFrameGetParent(view.topRightShade.ui) != face) {Trace("FAIL: icon decoration migration");}
            fx = view.getPressFx();
            view.enablePressFx();
            if (fx == 0 || view.getPressFx() != fx || view.getClickBtn().ui != hit || DzFrameGetParent(hit) != DzGetGameUI()) {
                Trace("FAIL: late or repeated icon press binding");
            }
            if (HaveSavedInteger(HASH_UI, face, HASH_KEY_UI_EXTEND_REPOINTER) ||
                !HaveSavedInteger(HASH_UI, hit, HASH_KEY_UI_EXTEND_REPOINTER) || !DzFrameGetPointValid(face, ANCHOR_CENTER)) {
                Trace("FAIL: icon anchor migration");
            }
            view.setPoint(ANCHOR_BOTTOMLEFT, DzGetGameUI(), ANCHOR_BOTTOMLEFT, 0.005, 0.16);
            if (HaveSavedInteger(HASH_UI, hit, HASH_KEY_UI_EXTEND_REPOINTER) || !DzFrameGetPointValid(hit, ANCHOR_BOTTOMLEFT)) {
                Trace("FAIL: icon plain anchor");
            }
            view.exRePoint(ANCHOR_CENTER, DzGetGameUI(), ANCHOR_CENTER, 0, 0);
            fx.testStep(true, true);
            view.destroy();
            if (HaveSavedInteger(HASH_UI, face, HASH_KEY_UI_ICON_PRESS_FX) || HaveSavedInteger(HASH_UI, hit, HASH_KEY_UI_EXTEND_REPOINTER)) {
                Trace("FAIL: icon press cleanup");
            }
            view = icon.create(DzGetGameUI());
            if (view.isResize || view.getPressFx() != 0 || view.clickBtn != 0) {Trace("FAIL: stale icon reuse");}
            else {Trace("PASS: icon reuse starts without resize or click state");}
            view.destroy();
        }
        if (rePointer.size != points || resizer.size != sizes) {Trace("FAIL: leaked resize bindings");}
        else {Trace("PASS: local resize binding counts unchanged");}
        Trace("[UT_DONE] icon_press");
    }
#endif

	function onInit () {
		//在游戏开始0.0秒后再调用
		trigger tr = CreateTrigger();
#ifdef ICON_PRESS_ACCEPTANCE
        UnitTestAutoTimer(1.0, 0.0, function verifyIconPress, null);
#endif
		TriggerRegisterTimerEventSingle(tr,0.5);
		TriggerAddCondition(tr,Condition(function (){
			BJDebugMsg("[Icon] 单元测试已加载");
			BJDebugMsg("测试指令:");
			BJDebugMsg("s1 - 创建/销毁基础图标");
			BJDebugMsg("-text <string> - 设置角落文字,如: -text 测试");
			BJDebugMsg("s3 - 开启/关闭流光效果");
			BJDebugMsg("s4 - 开启/关闭暗遮罩");
			BJDebugMsg("s5 - 测试点击事件");
			BJDebugMsg("s7 - 显示/隐藏图标");
			BJDebugMsg("s8 - 开启自动尺寸");
			BJDebugMsg("s9 - 循环切换右下角文字大小(2-5)");
			BJDebugMsg("-destroy - 销毁图标");
			BJDebugMsg("-size(x,y) - 设置图标大小,如: -size 0.04 0.04");
			BJDebugMsg("-cornersize <size> - 设置右下角文字大小,如: -cornersize 3");
			BJDebugMsg("-cornerpadding <padding> - 设置右下角文字内边距,如: -cornerpadding 0.005");
			BJDebugMsg("-toprightpadding <padding> - 设置右上角文字内边距,如: -toprightpadding 0.001");
			BJDebugMsg("-topright <text> <size> - 设置右上角文字,如: -topright 新 3");
			BJDebugMsg("s11 - 创建0.035的icon(右上角padding=0.001, 右下角padding=0.0015)");
			DestroyTrigger(GetTriggeringTrigger());
		}));
		tr = null;

		UnitTestRegisterChatEvent(function () {
			string str = GetEventPlayerChatString();

			if (SubStringBJ(str,1,1) == "-") {
				TTestActUTIcon1(SubStringBJ(str,2,StringLength(str)));
				return;
			}
			if (str == "s1") TTestUTIcon1(GetTriggerPlayer());
			else if(str == "s3") TTestUTIcon3(GetTriggerPlayer());
			else if(str == "s4") TTestUTIcon4(GetTriggerPlayer());
			else if(str == "s5") TTestUTIcon5(GetTriggerPlayer());
			else if(str == "s7") TTestUTIcon7(GetTriggerPlayer());
			else if(str == "s8") TTestUTIcon8(GetTriggerPlayer());
			else if(str == "s9") TTestUTIcon9(GetTriggerPlayer());
			else if(str == "s11") TTestUTIcon11(GetTriggerPlayer());
		});

	}

}
//! endzinc

#endif
