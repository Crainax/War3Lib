#ifndef TooltipV2GridIncluded
#define TooltipV2GridIncluded
#include "Crainax/ui/constants/UIConstants.j"
#include "Crainax/ui/tooltip/TooltipV2Theme.h"
//! zinc
library TooltipV2Grid requires UITocInit {
    // 仅由 TooltipV2 拥有；模型与两组原生帧分离，清空模型仍保留可复用帧。
    public struct tooltipV2Grid {
        private static integer live = 0;
        private integer size;
        private integer requestedColumns;
        private integer columns;
        private real iconSize;
        private real scale;
        private real cellWidth;
        private real width;
        private real height;
        private static string path[];
        private static string caption[];
        private static boolean owned[];
        private static integer image[];
        private static integer label[];
        private static integer shadow[];
        private static integer used[];
        private static integer shown[];
        private static integer dim[];
        private static real rowHeight[];
        private static integer parent[];
        static method create() -> thistype {
            thistype this;
            this = allocate(); if (this == 0) { return 0; }
            live += 1; size = 0;
            used[this*2] = 0; used[this*2+1] = 0;
            shown[this*2] = 0; shown[this*2+1] = 0;
            return this;
        }
        method reset(integer cols, real icon) {
            integer i;
            for (0 <= i < size) { path[this*50+i] = null; caption[this*50+i] = null; }
            size = 0; requestedColumns = IMaxBJ(1,IMinBJ(8,cols)); iconSize = RMaxBJ(0.012,RMinBJ(0.05,icon));
        }
        method add(string art, string name, boolean collected) -> boolean {
            if (size >= 50) { return false; }
            if (art == "" || art == null) { art = "UI\\Widgets\\EscMenu\\Human\\blank-background.blp"; }
            if (name == null) { name = ""; }
            path[this*50+size] = art; caption[this*50+size] = name; owned[this*50+size] = collected;
            size += 1; return true;
        }
        // 只准备后备组；前台的文字、阴影和数量在提交前保持不变。
        method prepare(integer bank, integer frame, real sx, real available, boolean active) {
            integer i;
            integer n = 0;
            integer index;
            if (active) { n = size; }
            parent[this*2+bank] = frame; scale = sx; width = available;
            columns = IMaxBJ(1,IMinBJ(requestedColumns,R2I(available/(iconSize*sx+TIPV2_META_GAP*sx))));
            cellWidth = available/columns;
            for (0 <= i < IMaxBJ(n,used[this*2+bank])) {
                index = this*100+bank*50+i;
                if (i < n) {
                    if (image[index] == 0) {
                        image[index] = DzCreateFrameByTagName("BACKDROP","TooltipV2GridIcon",frame,"",0);
                        DzFrameSetIgnoreTrackEvents(image[index],true); DzFrameSetPriority(image[index],1);
                        shadow[index] = DzCreateFrameByTagName("BACKDROP","TooltipV2GridShadow",image[index],TEMPLATE_IMAGE,0);
                        DzFrameSetIgnoreTrackEvents(shadow[index],true); DzFrameSetPriority(shadow[index],2);
                        DzFrameSetTexture(shadow[index],"UI\\Widgets\\EscMenu\\Human\\editbox-background.blp",0);
                        label[index] = DzCreateFrameByTagName("TEXT","TooltipV2GridCaption",frame,"T1",0);
                        DzFrameSetIgnoreTrackEvents(label[index],true); DzFrameSetPriority(label[index],3);
                        DzFrameSetFont(label[index],"fonts\\YaHeiBold.ttf",0.009,0); DzFrameSetTextAlignment(label[index],9);
                    }
                    DzFrameShow(image[index],true); DzFrameSetTexture(image[index],path[this*50+i],0);
                    DzFrameSetSize(image[index],iconSize*scale,iconSize);
                    // 后备组可能在测量中被取消。只记录灰态，提交为前台前不能点亮遮罩。
                    DzFrameShow(shadow[index],false);
                    dim[index] = 255; if (owned[this*50+i]) { dim[index] = 0; }
                    DzFrameSetSize(shadow[index],iconSize*scale,iconSize);
                    DzFrameShow(label[index],caption[this*50+i] != "" && caption[this*50+i] != null);
                    DzFrameSetText(label[index],""); DzFrameSetSize(label[index],0,0);
                    DzFrameSetText(label[index],caption[this*50+i]);
                    DzFrameSetTextColor(label[index],0xff8a9496);
                    if (owned[this*50+i]) { DzFrameSetTextColor(label[index],0xffe4eceb); }
                    DzFrameClearAllPoints(label[index]); DzFrameSetPoint(label[index],ANCHOR_TOPLEFT,frame,ANCHOR_TOPLEFT,0,0);
                    DzFrameSetSize(label[index],RMaxBJ(0.006*scale,cellWidth-TIPV2_META_GAP*scale),0);
                } else {
                    DzFrameShow(image[index],false); DzFrameShow(label[index],false); DzFrameShow(shadow[index],false);
                }
            }
            used[this*2+bank] = IMaxBJ(used[this*2+bank],n); shown[this*2+bank] = n;
        }
        method measure(integer bank) -> boolean {
            integer i;
            integer row;
            integer rows = (size+columns-1)/columns;
            real h;
            boolean valid = true;
            height = 0;
            for (0 <= i < rows) { rowHeight[this*50+i] = iconSize; }
            for (0 <= i < size) {
                if (caption[this*50+i] != "" && caption[this*50+i] != null) {
                    h = DzFrameGetRealHeight(label[this*100+bank*50+i]);
                    if (h <= 0.00001) { valid = false; }
                    row = i/columns;
                    rowHeight[this*50+row] = RMaxBJ(rowHeight[this*50+row],iconSize+3*TIPV2_PX+h);
                }
            }
            for (0 <= i < rows) { height += rowHeight[this*50+i]; }
            if (rows > 1) { height += (rows-1)*TIPV2_BLOCK_GAP; }
            height = RMaxBJ(0.001,height);
            return valid;
        }
        method getWidth() -> real { return width; }
        method getHeight() -> real { return height; }
        method place(integer bank, real x, real y) {
            integer i;
            integer index;
            integer col;
            real px;
            for (0 <= i < size) {
                col = ModuloInteger(i,columns); index = this*100+bank*50+i;
                if (i > 0 && col == 0) { y = y-rowHeight[this*50+i/columns-1]-TIPV2_BLOCK_GAP; }
                px = x+col*cellWidth;
                DzFrameClearAllPoints(image[index]); DzFrameSetPoint(image[index],ANCHOR_TOPLEFT,parent[this*2+bank],ANCHOR_TOPLEFT,px,y);
                DzFrameClearAllPoints(shadow[index]); DzFrameSetPoint(shadow[index],ANCHOR_TOPLEFT,image[index],ANCHOR_TOPLEFT,0,0);
                DzFrameClearAllPoints(label[index]); DzFrameSetPoint(label[index],ANCHOR_TOPLEFT,parent[this*2+bank],ANCHOR_TOPLEFT,px,y-iconSize-3*TIPV2_PX);
            }
        }
        // 只按该组的已绘制快照切换，不能读取下一张卡的 size 或 owned。
        method showShadows(integer bank, boolean visible) {
            integer i;
            integer index;
            for (0 <= i < shown[this*2+bank]) {
                index = this*100+bank*50+i;
                DzFrameShow(shadow[index],visible && dim[index] != 0);
                // 父帧重新显示会覆盖子帧的透明度。
                if (visible) { DzFrameSetAlpha(shadow[index],dim[index]); }
            }
        }
#if CURRENT_BUILD_VERSION == VERSION_UNITTEST
        static method liveCount() -> integer { return live; }
        method getImage(integer bank, integer i) -> integer {
            if (bank < 0 || i < 0 || i >= shown[this*2+bank]) { return 0; }
            return image[this*100+bank*50+i];
        }
        method getCaption(integer bank, integer i) -> integer {
            if (bank < 0 || i < 0 || i >= shown[this*2+bank]) { return 0; }
            return label[this*100+bank*50+i];
        }
        method getShadow(integer bank, integer i) -> integer {
            if (bank < 0 || i < 0 || i >= shown[this*2+bank]) { return 0; }
            return shadow[this*100+bank*50+i];
        }
#endif
        method onDestroy() {
            integer i;
            integer bank;
            integer index;
            for (0 <= bank < 2) {
                for (0 <= i < used[this*2+bank]) {
                    index = this*100+bank*50+i;
                    DzDestroyFrame(shadow[index]); DzDestroyFrame(image[index]); DzDestroyFrame(label[index]);
                    image[index] = 0; label[index] = 0; shadow[index] = 0;
                }
                used[this*2+bank] = 0; shown[this*2+bank] = 0; parent[this*2+bank] = 0;
            }
            for (0 <= i < size) { path[this*50+i] = null; caption[this*50+i] = null; }
            size = 0; live -= 1;
        }
    }
}
//! endzinc
#endif
