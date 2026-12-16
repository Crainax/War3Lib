#ifndef UTItemTransportIncluded
#define UTItemTransportIncluded
#undef OriginMapUnitTestMode
#define EmptyMapUnitTestMode

//! zinc
// 默认测试托管。定义 TRANSPORT_LEGACY 另起一局测试完全不启用托管的旧图。
library UTItemTransport requires ItemTransport, ItemOverlap, ItemDecorate {
    private unit hero = null;
    private item gear = null;
    private integer calls = 0;
    private integer notices = 0;
    private integer lastSlot = 0;
    private integer expected = 0;

    private function check(boolean ok, string name) {
        assert.Boolean(ok, "[NativeBag] " + name);
    }

    private function sameSlot(integer pos) {
        check(IssueTargetOrderById(hero, DzGetInventoryDropSlotOrderID(pos - 1), UnitItemInSlot(hero, pos - 1)), "KK same-slot order " + I2S(pos));
    }

    private function start() {
        item other;
        item potion;
        integer base;
        Trace("[NativeBag] classic drop=" + I2S(OrderId("dropitem")) + " drag=" + I2S(OrderId("itemdrag00"))
            + " query=" + I2S(DzGetInventoryDropSlotOrderID(0)));
#ifndef TRANSPORT_LEGACY
        check(DzStartManageInventory(26), "start KK inventory");
        itemTransport.enableManaged();
#endif
        hero = CreateUnit(Player(0), 'Hpal', 0., 0., 270.);
#ifndef TRANSPORT_LEGACY
        check(DzSetUnitInventorySize(hero, 8) && UnitInventorySize(hero) == 8, "eight managed slots");
#endif
        itemTransport.registerEvent(hero);
        itemOverlap.register('pghe');
        itemTransport.registerCallBack(function() {
            calls += 1;
            lastSlot = itemTransport.getCallbackPosition();
            check(itemTransport.getCallbackUnit() == hero && itemTransport.getCallbackItem() == UnitItemInSlot(hero, lastSlot - 1), "callback snapshot");
        });
        RegisterItemDecorateRefresh(function() { notices += 1; });
        gear = CreateItem('rat6', 0., 0.);
        other = CreateItem('rat9', 0., 0.);
        SetItemDecorateIcon(gear, "ReplaceableTextures\\CommandButtons\\BTNClawsOfAttack.blp");
        SetItemDecorateGrow(gear, 0);
        SetItemTypeDecorateGrow('rat6', 0);
        TransferItemDecorate(gear, other);
        check(notices == 4, "four decoration notifications");
        check(UnitAddItem(hero, gear), "first slot");
#ifdef TRANSPORT_LEGACY
        check(UnitInventorySize(hero) == 6 && itemTransport.revision(hero) == 0, "legacy six without management");
        SelectUnitForPlayerSingle(hero, Player(0));
        RemoveItem(other);
#else
        check(DzUnitAddItemToSlot(hero, other, 6), "slot seven");
        potion = CreateItem('pghe', 0., 0.);
        check(GetItemType(potion) == ITEM_TYPE_CHARGED, "charged stack fixture");
        SetItemCharges(potion, 3);
        check(DzUnitAddItemToSlot(hero, potion, 7), "potion in slot eight");
        other = CreateItem('pghe', 0., 0.);
        SetItemCharges(other, 2);
        UnitAddItem(hero, other);
        check(GetItemCharges(potion) == 5 && UnitItemInSlot(hero, 1) == null, "stack across slot six exactly once");
        base = itemTransport.revision(hero);
        itemTransport.confirmDoubleClick(Player(1), hero, 7, base);
        sameSlot(7);
#endif
        other = null;
        potion = null;
    }

    private function onInit() {
        UnitTestAutoTimer(1.0, 0., function start, null);
#ifdef TRANSPORT_LEGACY
        UnitTestAutoTimer(2.0, 1.0, function() {
            if (GetLocalPlayer() == Player(0)) {
                KKCommandButtonClick(DzFrameGetItemBarButton(0), 4);
                KKCommandButtonClick(DzFrameGetItemBarButton(0), 4);
            }
        }, function() {
            check(calls == 1 && lastSlot == 1, "legacy native double right");
            Trace("[NativeBag] DONE");
        });
#else
        UnitTestAutoTimer(2., 0.3, function() {
            check(calls == 0, "drag back and foreign proof ignored");
            itemTransport.confirmDoubleClick(Player(0), hero, 1, itemTransport.revision(hero));
            sameSlot(1);
        }, function() {
            check(calls == 1 && lastSlot == 1, "proof before native event slot one");
            sameSlot(7);
        });
        UnitTestAutoTimer(2.5, 0.2, function() {
            itemTransport.confirmDoubleClick(Player(0), hero, 7, itemTransport.revision(hero));
        }, function() {
            check(calls == 2 && lastSlot == 7, "native event before proof slot seven");
            expected = itemTransport.revision(hero);
            itemTransport.setSuppress(hero, true);
            itemTransport.setSuppress(hero, true);
            itemTransport.setSuppress(hero, false);
            check(itemTransport.isSuppressed(hero), "nested suppression");
            itemTransport.confirmDoubleClick(Player(0), hero, 7, itemTransport.revision(hero));
            sameSlot(7);
            itemTransport.setSuppress(hero, false);
        });
        UnitTestAutoTimer(3., 1., function() {
            check(calls == 2 && !itemTransport.isSuppressed(hero), "sort suppressed");
            sameSlot(7);
            itemTransport.confirmDoubleClick(Player(0), hero, 7, expected);
        }, function() {
            check(calls == 2, "expired revision ignored");
            sameSlot(1);
            itemTransport.confirmDoubleClick(Player(0), hero, 1, itemTransport.revision(hero));
            UnitRemoveItem(hero, gear);
            UnitAddItem(hero, CreateItem('rat6', 0., 0.));
        });
        UnitTestAutoTimer(4.5, 0., function() {
            check(calls == 2, "same type replacement rejected");
            Trace("[NativeBag] DONE");
        }, null);
#endif
    }
}
//! endzinc
#endif
