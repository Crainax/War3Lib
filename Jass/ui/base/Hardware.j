#ifndef HardwareIncluded
#define HardwareIncluded

#include "Crainax/ui/constants/UIConstants.j" // UI常量

//! zinc
/*
结构体
硬件事件(按/滑/帧事件)
*/
library Hardware requires BzAPI {

	public struct hardware []{
		// 注册一个左键抬起事件
		static method regLeftUpEvent (code func) {
			DzTriggerRegisterMouseEventByCode(null,FRAME_MOUSE_LEFT,FRAME_EVENT_KEY_UP,false,func);
		}
		// 注册一个左键按下事件
		static method regLeftDownEvent (code func) {
			DzTriggerRegisterMouseEventByCode(null,FRAME_MOUSE_LEFT,FRAME_EVENT_KEY_PRESSED,false,func);
		}
		// 注册一个右键按下事件
		static method regRightDownEvent (code func) {
			DzTriggerRegisterMouseEventByCode(null,FRAME_MOUSE_RIGHT,FRAME_EVENT_KEY_PRESSED,false,func);
		}
		// 注册一个右键抬起事件
		static method regRightUpEvent (code func) {
			DzTriggerRegisterMouseEventByCode(null,FRAME_MOUSE_RIGHT,FRAME_EVENT_KEY_UP,false,func);
		}
		// 注册一个中键按下事件
		static method regMiddleDownEvent (code func) {
			DzTriggerRegisterMouseEventByCode(null,FRAME_MOUSE_MIDDLE,FRAME_EVENT_KEY_PRESSED,false,func);
		}
		// 注册一个中键抬起事件
		static method regMiddleUpEvent (code func) {
			DzTriggerRegisterMouseEventByCode(null,FRAME_MOUSE_MIDDLE,FRAME_EVENT_KEY_UP,false,func);
		}
		// 注册一个滚轮事件,不能异步注册
		static method regWheelEvent (code func) {
			if (trWheel == null) {trWheel = CreateTrigger();}
			TriggerAddCondition(trWheel, Condition(func));
		}
		// 注册一个绘制事件,不能异步注册
		static method regUpdateEvent (code func) {
			if (trUpdate == null) {trUpdate = CreateTrigger();}
			TriggerAddCondition(trUpdate, Condition(func));
		}
		// 注册一个窗口变化事件,不能异步注册
		static method regResizeEvent (code func) {
			if (trResize == null) {trResize = CreateTrigger();}
			TriggerAddCondition(trResize, Condition(func));
		}
		// 注册一个鼠标移动事件,不能异步注册
		static method regMoveEvent (code func) {
			if (trMove == null) {trMove = CreateTrigger();}
			TriggerAddCondition(trMove, Condition(func));
		}

		// 获取鼠标的实数坐标X(0-0.8)
		static method getMouseX ()  -> real {
			integer width = DzGetClientWidth();
			if (width > 0) return DzGetMouseXRelative()* 0.8 / width;
			else return 0.1;
		}

		// 获取鼠标的实数坐标Y(0-0.6)
		static method getMouseY ()  -> real {
			integer height = DzGetClientHeight();
			if (height > 0) return 0.6 - DzGetMouseYRelative()* 0.6 / height;
			else return 0.1; // 防止除以0
		}

		private {
			static trigger trWheel = null;
			static trigger trUpdate = null;
			static trigger trResize = null;
			static trigger trMove = null;
		}

		static method onInit () {
			//在游戏开始0.0秒后再调用
			trigger tr = CreateTrigger();
			TriggerRegisterTimerEventSingle(tr,0.0);
			TriggerAddCondition(tr,Condition(function (){
				// 滚轮事件
				DzTriggerRegisterMouseWheelEventByCode(null,false,function (){
					TriggerEvaluate(trWheel);
				});
				// 帧绘制事件
				DzFrameSetUpdateCallbackByCode(function (){
					TriggerEvaluate(trUpdate);
				});
				// 窗口大小变化事件
				DzTriggerRegisterWindowResizeEventByCode(null, false, function (){
				 TriggerEvaluate(trResize);
				});
				// 鼠标移动事件
				DzTriggerRegisterMouseMoveEventByCode(null, false, function (){
				 TriggerEvaluate(trMove);
				});
				DestroyTrigger(GetTriggeringTrigger());
			}));
			tr = null;
		}
	}
}

//! endzinc
#endif
