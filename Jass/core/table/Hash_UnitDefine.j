#ifndef HASHUnitDefineIncluded
#define HASHUnitDefineIncluded

/*
单位哈希表定义
*/

//-------------------这些都是暂时用不到的-------------------
#define HASH_KEY_UNIT_UNITATTR  -1 //储存的单位属性结构体
#define HASH_KEY_UNIT_HEROATTR  -2 //储存的英雄属性结构体
#define HASH_KEY_UNIT_UNITREGEN -3 //储存的单位回复属性结构体
#define HASH_KEY_UNIT_MONSTER   -4 //储存的怪物结构体
#define HASH_KEY_UNIT_UNITSPELL  -5 //储存的单位技能结构体

// 怪物掉落相关键值 (预留20个空间 1800-1819)
#define HASH_KEY_UNIT_DROP_TYPES    -6 //怪物掉落物品类型数组起始键值
// 怪物掉落概率相关键值 (预留20个空间 1820-1839)
#define HASH_KEY_UNIT_DROP_CHANCES  -7 //怪物掉落物品概率数组起始键值
// 怪物掉落数量键值
#define HASH_KEY_UNIT_DROP_COUNT    -8 //怪物掉落物品数量

// 单位技能相关键值 (预留200个空间 1800-1999)
#define HASH_KEY_UNIT_UNITSPELL_IDS    -9 //单位技能ID数组起始键值

#define HASH_KEY_UNIT_SIMPLESPELL_IDS    -10 //单位技能(简单)ID数组起始键值
#define HASH_KEY_UNIT_SIMPLESPELL_LEVELS  -11 //单位简单技能等级数组起始键值

//--------------------------------------------------------

// BindEffect 特效存储键位（共21个）  100-300都不要用
#define HASH_UNIT_EFFECT_COUNT 100    // 特效数量(100-120)
#define HASH_UNIT_EFFECT_1     101    // 特效存储位 1
#define HASH_UNIT_EFFECT_2     102    // 特效存储位 2
#define HASH_UNIT_EFFECT_3     103    // 特效存储位 3
#define HASH_UNIT_EFFECT_4     104    // 特效存储位 4
#define HASH_UNIT_EFFECT_5     105    // 特效存储位 5
#define HASH_UNIT_EFFECT_6     106    // 特效存储位 6
#define HASH_UNIT_EFFECT_7     107    // 特效存储位 7
#define HASH_UNIT_EFFECT_8     108    // 特效存储位 8
#define HASH_UNIT_EFFECT_9     109    // 特效存储位 9
#define HASH_UNIT_EFFECT_10    110    // 特效存储位 10
#define HASH_UNIT_EFFECT_11    111    // 特效存储位 11
#define HASH_UNIT_EFFECT_12    112    // 特效存储位 12
#define HASH_UNIT_EFFECT_13    113    // 特效存储位 13
#define HASH_UNIT_EFFECT_14    114    // 特效存储位 14
#define HASH_UNIT_EFFECT_15    115    // 特效存储位 15
#define HASH_UNIT_EFFECT_16    116    // 特效存储位 16
#define HASH_UNIT_EFFECT_17    117    // 特效存储位 17
#define HASH_UNIT_EFFECT_18    118    // 特效存储位 18
#define HASH_UNIT_EFFECT_19    119    // 特效存储位 19
#define HASH_UNIT_EFFECT_20    120    // 特效存储位 20

//BUFF位置:
#define HASH_UNIT_IMMUTE_TIME_LEFT  300 // 单位无敌时间剩余
#define HASH_UNIT_DEFENSE_REDUCE_VALUE 301  //破防效果1-10 (301-310都用了)
#define HASH_UNIT_POISON_DAMAGE 320  //中毒伤害




// 2400开始可继续添加新的键值定义...

#define KEY_UNIT_MOVE_SPEED                  237960560 //单位的移速记录
#define KEY_UNIT_MOVE_SPEED_BASE_REAL        237960561 // 单位基础移速缓存（real）
#define KEY_UNIT_MOVE_SPEED_UP_RATE          237960562 // 单位移速增幅累计值（real）
#define KEY_UNIT_MOVE_SPEED_DOWN_RATE        237960563 // 单位移速减幅累计值（real）
#define KEY_UNIT_MOVE_SPEED_BONUS_REAL       237960564 // 单位移速固定加成（real）
#define KEY_UNIT_ATTACK_INTERVAL_CACHE       255610124 // 攻击间隔小于地图设置的缓存值

// 单位攻击力扩展键值（支持超过 21 亿的攻击力）
#define KEY_UNIT_ATTACK_SCALE_EXP            255610125 // 攻击力扩展缩放指数 n
#define KEY_UNIT_ATTACK_SCALE_FACTOR         255610126 // 攻击力扩展缩放倍数 10^n

// 单位攻击基础值与百分比/定值加成（实数缓存）
#define KEY_UNIT_ATTACK_BASE_REAL            255610127 // 单位基础攻击缓存（real）
#define KEY_UNIT_ATTACK_UP_RATE              255610128 // 单位攻击增幅累计值（real）
#define KEY_UNIT_ATTACK_DOWN_RATE            255610129 // 单位攻击减幅累计值（real）
#define KEY_UNIT_ATTACK_BONUS_REAL           255610130 // 单位攻击固定加成（real，仅用于非 BigInteger 链路）

// 英雄主属性类型（0 力量 / 1 敏捷 / 2 智力），优先从此键读取，可被其他系统覆盖
#define KEY_UNIT_MAIN_ATTR_TYPE              255610131

// 单位防御基础值与百分比/定值加成
#define KEY_UNIT_DEFENSE_BASE_INTEGER        255610132 // 单位基础防御缓存（integer）
#define KEY_UNIT_DEFENSE_UP_RATE             255610133 // 单位防御增幅累计值（real）
#define KEY_UNIT_DEFENSE_DOWN_RATE           255610134 // 单位防御减幅累计值（real）
#define KEY_UNIT_DEFENSE_BONUS_INTEGER       255610135 // 单位防御固定加成（integer）

// 单位生命值基础值与百分比/定值加成
#define KEY_UNIT_HP_BASE_REAL                255610136 // 单位基础生命值缓存（real）
#define KEY_UNIT_HP_UP_RATE                  255610137 // 单位生命值增幅累计值（real）
#define KEY_UNIT_HP_DOWN_RATE                255610138 // 单位生命值减幅累计值（real）
#define KEY_UNIT_HP_BONUS_REAL               255610139 // 单位生命值固定加成（real）

// 单位魔法值基础值与百分比/定值加成
#define KEY_UNIT_MP_BASE_REAL                255610140 // 单位基础魔法值缓存（real）
#define KEY_UNIT_MP_UP_RATE                  255610141 // 单位魔法值增幅累计值（real）
#define KEY_UNIT_MP_DOWN_RATE                255610142 // 单位魔法值减幅累计值（real）
#define KEY_UNIT_MP_BONUS_REAL               255610143 // 单位魔法值固定加成（real）

// 主 / 次属性增减幅（英雄虚拟属性扩展用）
#define KEY_UNIT_MAIN_ATTR_UP_RATE           255610144 // 主属性增幅累计值（real）
#define KEY_UNIT_MAIN_ATTR_DOWN_RATE         255610145 // 主属性减幅累计值（real）
#define KEY_UNIT_SUB_ATTR_UP_RATE            255610146 // 次属性增幅累计值（real）
#define KEY_UNIT_SUB_ATTR_DOWN_RATE          255610147 // 次属性减幅累计值（real）

// 英雄三维属性（力量/敏捷/智力）增减幅与定值加成（独立于攻击/防御/魔法值）
#define KEY_UNIT_STR_UP_RATE                 255610148 // 力量增幅累计值（real）
#define KEY_UNIT_STR_DOWN_RATE               255610149 // 力量减幅累计值（real）
#define KEY_UNIT_STR_BONUS_REAL              255610150 // 力量固定加成（real）
#define KEY_UNIT_AGI_UP_RATE                 255610151 // 敏捷增幅累计值（real）
#define KEY_UNIT_AGI_DOWN_RATE               255610152 // 敏捷减幅累计值（real）
#define KEY_UNIT_AGI_BONUS_REAL              255610153 // 敏捷固定加成（real）
#define KEY_UNIT_INT_UP_RATE                 255610154 // 智力增幅累计值（real）
#define KEY_UNIT_INT_DOWN_RATE               255610155 // 智力减幅累计值（real）
#define KEY_UNIT_INT_BONUS_REAL              255610156 // 智力固定加成（real）

// 英雄三维属性禁用与跨属性共享开关（布尔标记）
#define KEY_UNIT_STR_DISABLED                255610157 // 力量属性是否被禁用（boolean）
#define KEY_UNIT_AGI_DISABLED                255610158 // 敏捷属性是否被禁用（boolean）
#define KEY_UNIT_INT_DISABLED                255610159 // 智力属性是否被禁用（boolean）
#define KEY_UNIT_STR_SELF_EXCLUDED           255610280 // 排除力量自身贡献，保留转入与原始转出（boolean，默认 false）
#define KEY_UNIT_AGI_SELF_EXCLUDED           255610281 // 排除敏捷自身贡献，保留转入与原始转出（boolean，默认 false）
#define KEY_UNIT_INT_SELF_EXCLUDED           255610282 // 排除智力自身贡献，保留转入与原始转出（boolean，默认 false）

// 跨属性共享：X 属性是否计入 Y 属性
#define KEY_UNIT_STR_TO_AGI_SHARE            255610160 // 力量是否计入敏捷（boolean）
#define KEY_UNIT_STR_TO_INT_SHARE            255610161 // 力量是否计入智力（boolean）
#define KEY_UNIT_AGI_TO_STR_SHARE            255610162 // 敏捷是否计入力量（boolean）
#define KEY_UNIT_AGI_TO_INT_SHARE            255610163 // 敏捷是否计入智力（boolean）
#define KEY_UNIT_INT_TO_STR_SHARE            255610164 // 智力是否计入力量（boolean）
#define KEY_UNIT_INT_TO_AGI_SHARE            255610165 // 智力是否计入敏捷（boolean）

// 单位魔法抗性（Resist）增减幅
#define KEY_UNIT_RESIST_UP_RATE              255610166 // 魔抗减伤 Up（0~1，使用 RealAdd 归一叠加）
#define KEY_UNIT_RESIST_DOWN_RATE            255610167 // 魔抗易伤 Down（线性累加）
#define KEY_UNIT_RESIST_FULL_COUNT           255610209 // 满额魔抗层数（AddUnitResistUp +/-1.0 可逆）

// UnitBuff 百分比破防来源栈（不影响旧 HASH_UNIT_DEFENSE_REDUCE_VALUE 固定值破防）
#define KEY_UNIT_DEFENSE_DOWN_PERCENT_ACTIVE_COUNT       255610210 // 百分比破防活跃来源数量
#define KEY_UNIT_DEFENSE_DOWN_PERCENT_INSTANCE_COUNT     255610211 // 单来源实例数量（source parent）
#define KEY_UNIT_DEFENSE_DOWN_PERCENT_APPLIED_RATE       255610212 // 单来源当前已应用最大减幅（source parent）
#define KEY_UNIT_DEFENSE_DOWN_PERCENT_INSTANCE_ID_BASE   255611000 // 单来源实例ID数组起始键（+ index）
#define KEY_UNIT_DEFENSE_DOWN_PERCENT_INSTANCE_RATE_BASE 255612000 // 单来源实例减幅数组起始键（+ index）

// 眩晕系统键值
#define KEY_UNIT_STUN_RESIST_UP_RATE         255610168 // 眩晕抗性（0~1，RealAdd 归一叠加）
#define KEY_UNIT_STUN_IMMUNE                 255610169 // 眩晕免疫标记（boolean/int）
#define KEY_UNIT_PAUSE_TIME_LEFT             255610170 // 眩晕剩余时间
#define KEY_UNIT_PAUSE_EFFX                  255610171 // 眩晕特效路径（string）
#define KEY_UNIT_PAUSE_LOC                   255610172 // 眩晕特效挂点（string）
#define KEY_UNIT_STUN_CD_LEFT                255610190 // 眩晕CD剩余时间（real）
#define KEY_UNIT_STUN_CD_DISABLED            255610191 // 眩晕CD禁用标记（boolean/int，true=禁用CD，无限眩晕）

//吸怪系统:返回位置与抗性/免疫
#define KEY_UNIT_BACK_X                  255610173 // 返回位置X
#define KEY_UNIT_BACK_Y                  255610174 // 返回位置Y
#define KEY_UNIT_ATTRACT_RESIST_UP_RATE  255610175 // 吸怪抗性（0~1，RealAdd 归一叠加）
#define KEY_UNIT_ATTRACT_IMMUNE          255610176 // 吸怪免疫标记（boolean/int）

// 限时跟随漂浮文字（TexttagUtils.ShowUnitHintTextTag）
// 说明：以 unit 的 handleId 作为父键，将“倒计时/偏移/texttag 句柄”存入 HASH_UNIT
// - KEY_UNIT_HINT_TIME:   剩余时间（real）
// - KEY_UNIT_HINT_OFFSET: X 偏移（real）
// - KEY_UNIT_HINT_TEXTTAG:文本标签句柄（texttag）
#define KEY_UNIT_HINT_TEXTTAG            255610177
#define KEY_UNIT_HINT_TIME               255610178
#define KEY_UNIT_HINT_OFFSET             255610179

// 超级速度系统键值（BeyondSpeed）
#define KEY_UNIT_SUPERSPEED_BONUS        255610180 // 累计加速值（integer，<=0 视为停止）
#define KEY_UNIT_SUPERSPEED_DISABLED     255610181 // 暂停补位移标记（boolean/integer，true=暂停）
#define KEY_UNIT_SUPERSPEED_EFX_PATH     255610182 // 残影特效路径（string）
// 运行态（每单位一份，用于采样和补位移计算）
#define KEY_UNIT_SUPERSPEED_X0           255610183 // 上一采样点X坐标（real）
#define KEY_UNIT_SUPERSPEED_Y0           255610184 // 上一采样点Y坐标（real）
#define KEY_UNIT_SUPERSPEED_X1           255610185 // 当前采样点X坐标（real）
#define KEY_UNIT_SUPERSPEED_Y1           255610186 // 当前采样点Y坐标（real）
#define KEY_UNIT_SUPERSPEED_N            255610187 // 特效播放计数（integer）
#define KEY_UNIT_SUPERSPEED_N2           255610188 // 采样间隔累计（real）
#define KEY_UNIT_SUPERSPEED_INTJ         255610189 // 采样间隔（real，默认0.02）

// Guarder 守卫系统键值
#define KEY_UNIT_GUARD_ATTACK_RANGE      255610192 // 守卫单位独立攻击范围（real，码）
#define KEY_UNIT_GUARD_AVUL_ADDED        255610193 // 是否由 Guarder 状态机添加过 Avul（integer 0/1）
#define KEY_UNIT_GUARD_SUPER_SPEED_ADDED 255610213 // 是否由 Guarder.addPet 添加过超级移速（integer 0/1）
#define KEY_UNIT_GUARD_DISABLE_OWNER_FOLLOW 255610214 // Guarder 是否禁用跟随主人/召回（integer 0/1）
#define KEY_UNIT_GUARD_SLEEP_TIME_LEFT   255610227 // Guarder 休眠剩余时间（real）
#define KEY_UNIT_GUARD_DISARM_LOCKED     255610229 // Guarder 休眠是否持有独立缴械锁（integer 0/1）

// [异度] 大帝战车复伤记录（父键为受击单位 handleId，+ playerIndex - 1，预留6个玩家槽）
#define KEY_UNIT_DADI_HIT_SESSION_BASE   255610230 // 本次上车世代（integer，255610230-255610235）
#define KEY_UNIT_DADI_LAST_HIT_TICK_BASE 255610236 // 本世代最后命中Tick（integer，255610236-255610241）
#define KEY_UNIT_STABLE_SYNC_ID          255610242 // 项目同步创建序号（integer，不参与 HandleID 数值裁决）

// 单位面板攻击图标自定义显示
#define KEY_UNIT_ATK_CORNER_TEXT         255610194 // 攻击图标角标文本（string）
#define KEY_UNIT_ATK_TEXTURE             255610195 // 攻击图标自定义贴图路径（string）
// 单位面板攻击数值自定义显示
#define KEY_UNIT_ATK_VALUE_STR           255610196 // 攻击数值自定义显示文本（string）

// [异度] 暴击真伤增减幅（基础值存 BigInteger）
#define KEY_UNIT_CRIT_TRUE_UP_RATE       255610205 // 暴击真伤增幅累计值（real）
#define KEY_UNIT_CRIT_TRUE_DOWN_RATE     255610206 // 暴击真伤减幅累计值（real）

// [异度] 单位最终受伤倍率
#define KEY_UNIT_DAMAGED_UP_RATE         255610207 // 受伤增加累计值（real）
#define KEY_UNIT_DAMAGED_DOWN_RATE       255610208 // 受伤减少累计值（real，RealAdd）

// [异度] 单位结算最终伤害倍率
#define KEY_UNIT_FINAL_DAMAGE_UP_RATE    255610220 // 结算最终伤害增加累计值（real）
#define KEY_UNIT_FINAL_DAMAGE_DOWN_RATE  255610221 // 结算最终伤害减少累计值（real，RealAdd）
#define KEY_UNIT_SPELL_RETURN_X          255610222 // 主动技能临时位移返回点X（real）
#define KEY_UNIT_SPELL_RETURN_Y          255610223 // 主动技能临时位移返回点Y（real）
#define KEY_UNIT_SPELL_RETURN_COUNT      255610224 // 主动技能临时位移返回点锁计数（integer）
#define KEY_UNIT_AJZN_DEFENSE_COUNT      255610225 // 乘天地·御悠然临时防御锁计数（integer）
#define KEY_UNIT_ATTACK_SPEED_RAW_REAL   255610226 // 单位未钳制攻速缓存（real，可为负数）

// UnitBuff 通用禁用类 DEBUFF
#define KEY_UNIT_SILENCE_TIME_LEFT       255610197 // 沉默剩余时间（real）
#define KEY_UNIT_DISARM_TIME_LEFT        255610198 // 缴械/禁用攻击剩余时间（real）
#define KEY_UNIT_SILENCE_NATIVE_ON       255610199 // 沉默 Dz native 已应用标记（boolean/int）
#define KEY_UNIT_DISARM_NATIVE_ON        255610200 // 缴械 Dz native 的共享锁计数（integer）
#define KEY_UNIT_DISARM_EFFECT_TIME_LEFT 255610228 // 需要显示沉默特效的缴械剩余时间（real）
#define KEY_UNIT_EX_PAUSE_LOCK_STUN      255610201 // EXPauseUnit 眩晕锁计数（integer）
#define KEY_UNIT_EX_PAUSE_LOCK_PRECAST   255610202 // EXPauseUnit 前摇锁计数（integer）
#define KEY_UNIT_EX_PAUSE_LOCK_TIMED_PRECAST 255610203 // EXPauseUnit 限时前摇锁计数（integer）
#define KEY_UNIT_EX_PAUSE_PRECAST_TIME_LEFT  255610204 // 限时前摇暂停剩余时间（real）

//异度用键位
#define KEY_UNIT_ARENA_PLAYER 10001     // 子键:属于玩家几的竞技场怪物
#define KEY_UNIT_GUAI_PLAYER 10002      // 子键:属于玩家几的竞技场怪物
#define KEY_UNIT_BOSS_PLAYER 10003      // 子键:是否属于BOSS
#define KEY_UNIT_TM_TRANSPORTING 10004  // TM副本的传送对象
#define KEY_MOSHOU_BINDING_ITEM 10005   // 魔兽绑定的物品
#define KEY_MOSHOU_BINDING_LEVEL 10006  // 魔兽绑定的等级
#define KEY_MOSHOU_BINDING_BUFF 10007   // 魔兽绑定的buff
#define KEY_MOSHOU_BINDING_RATE 10008   // 魔兽绑定的伤害比例
#define KEY_MOSHOU_BINDING_MIRROR 10009   // 魔兽是不是分身
#define KEY_UNIT_IS_GUARDER 10010        // 是否登记为 Guarder 守卫
#define KEY_MOSHOU_BINDING_MIRROR_UNIT 10011   // 本体魔兽的分身单位句柄

// 魔兽直伤：存储的“总伤害量”（real）。当 MOSHOU_DAMAGE_TYPE_*_DIRECT 使用该键直接造成伤害
#define KEY_MOSHOU_BINDING_TOTAL_DAMAGE 10012   // 魔兽直伤总伤害量（real）
#define KEY_UNIT_CURRENT_SKIN_MODEL_PATH 10013  // 当前皮肤模型路径（string）
#define KEY_UNIT_SKIN_BASE_ATTACK_RANGE 10014   // 单位基础攻击距离缓存（real）
#define KEY_UNIT_BOSS_FANGKA 10015              // 进攻BOSS防卡计数
#define KEY_UNIT_BOSS_ATTACK_BASE 10016         // 进攻BOSS强制攻击基地标记
#define KEY_UNIT_REWARD_DROP_RATE 10017         // 单位奖励/掉落倍率（real）
#define KEY_YEGUAI_MONSTER_STOP_AVUL 10018      // 停怪系统是否为野怪添加过Avul（integer 0/1）
#define KEY_UNIT_MAJIA_DAMAGE_REAL 10019        // 马甲模拟伤害值（real）
#define KEY_UNIT_SIMULATE_DEATH_CALLBACK 10020  // 马甲死亡回调（OnSimulateDeath）
#define KEY_UNIT_SIMULATE_DAMAGE_CALLBACK 10021 // 马甲伤害回调（OnSimulateDamage）
#define KEY_UNIT_SIMULATE_EFFECT_PATH 10022     // 马甲伤害特效路径（string）
#define KEY_MOSHOU_TEMP_MULTI_BONUS 10023       // 魔兽实例临时多重射加值（integer）
#define KEY_MOSHOU_TEMP_RANGE_BONUS 10024       // 魔兽实例临时射程加值（integer）
#define KEY_MOSHOU_TEMP_ATTACK_SPEED_BONUS 10025 // 魔兽实例临时攻速加值（real）
#define KEY_UNIT_KILL_REWARD_GOLD_EXTRA_RATE 10026 // 本次伤害击杀额外金币倍率（real）
#define KEY_UNIT_KILL_REWARD_ARENA_JIEJING_EXTRA_RATE 10027 // 本次伤害击杀额外竞技场结晶进度倍率（real）
#define KEY_UNIT_YEGUAI_GOLD_RATE 10028             // 普通野怪创建时快照的超前金币收益倍率（real）

// 装备 helper 召唤物运行态
#define KEY_UNIT_HELPER_SMART_POINT_TRIGGER 255610215  // helper 右键点地触发器
#define KEY_UNIT_HELPER_SMART_TARGET_TRIGGER 255610216 // helper 右键点单位触发器
#define KEY_UNIT_HELPER_DEATH_TRIGGER 255610217        // helper 死亡清理触发器
#define KEY_UNIT_HELPER_SLOT_GROUP 255610218           // helper 所属固定槽组
#define KEY_UNIT_HELPER_SLOT_INDEX 255610219           // helper 所属固定槽位

// [异度] 进攻BOSS运行态
#define KEY_UNIT_NORMAL_BOSS_RUNTIME_INDEX 10117       // 普通进攻BOSS运行态数组索引
#define KEY_UNIT_TAITAN_RUNTIME 10120                  // 泰坦最终BOSS运行态标记
#define KEY_UNIT_BOSS_FANGKA_RUNTIME_INDEX 10121       // 进攻BOSS防卡运行态数组索引
#define KEY_UNIT_BOSS_FANGKA_DAMAGE_TARGET 10122       // 进攻BOSS防卡最近伤害来源单位
#define KEY_UNIT_BOSS_FANGKA_DAMAGE_TICK 10123         // 进攻BOSS防卡最近伤害记录tick
#define KEY_UNIT_BOSS_FANGKA_DASH_TICK 10124           // 进攻BOSS防卡最近冲刺tick
#define KEY_UNIT_BOSS_FANGKA_DASHING 10125             // 进攻BOSS防卡冲刺中标记
#define KEY_UNIT_BOSS_FANGKA_STUCK_COUNT 10126         // 进攻BOSS回基地无进展累计
#define KEY_UNIT_BOSS_FANGKA_LAST_BASE_DISTANCE 10127  // 进攻BOSS上次到基地距离
#define KEY_UNIT_BOSS_FANGKA_DASH_ATTACK 10128         // 进攻BOSS冲刺结束后补攻击标记
#define KEY_UNIT_BOSS_FANGKA_RETURNING 10129           // 进攻BOSS回基地加速推进标记
#define KEY_UNIT_BOSS_FANGKA_RETURN_SPEED 10130        // 进攻BOSS回基地加速推进速度（real）

// [异度] 进攻怪技能运行态
#define GUAI_ATTACK_WEAKEN_UNIT_KEY 5101       // 蚀攻降低比例（real）
#define GUAI_ATTR_WEAKEN_UNIT_KEY 5102         // 蚀魂降低比例（real）
#define GUAI_NATURE_ATTRACTION_UNIT_KEY 5104   // 自然吸引队列占用标记
#define GUAI_FROST_PUNISH_UNIT_KEY 5105        // 冰霜惩罚队列占用标记
#define GUAI_ATTACK_SPELL_UNIT_KEY 5204        // 当前单位是否拥有攻击触发类技能

// [异度] 竞技场怪技能运行态
#define ARENA_SPELL_ARMOR_INIT_KEY 5601        // 重甲岗哨创建加护甲初始化标记
#define ARENA_SPELL_RESIST_INIT_KEY 5602       // 魔抗树皮创建加魔抗初始化标记
#define ARENA_SPELL_IMMUNE_INIT_KEY 5603       // 免疫控制创建免控初始化标记

// [异度] 副本怪技能运行态
#define FUBEN_MAGIC_BARRIER_UNIT_KEY 6101      // 魔法屏障队列占用标记
#define FUBEN_JS_WAVE_TIMER_KEY 6102           // 净水波计时器句柄（存于HASH_UNIT）

// [异度] 光环运行态
#define KEY_UNIT_AURA_TIMER_BASE 10200         // 单位光环计时器起始键（+ AURA_TYPE_*）
#define KEY_UNIT_ITEMSHOP_STORE_BUYER 10220    // 物品商店马甲单位绑定的购买者

// [异度] 单位装备套装占位（父键为 unit，值为 item handle id）
#define TAOZHUANG_1 345123
#define TAOZHUANG_2 346819
#define TAOZHUANG_3 346981
#define TAOZHUANG_4 347123
#define TAOZHUANG_5 347160
#define TAOZHUANG_6 347189
#define TAOZHUANG_7 347195
#define TAOZHUANG_8 347214
#define TAOZHUANG_9 347246
#define TAOZHUANG_10 347279
#define TAOZHUANG_11 347297
#define TAOZHUANG_12 347303
#define TAOZHUANG_13 347329

// [异度] 单位唯一装备占位（父键为 unit，值为 item handle id）
#define SOLE_WING 2031411
#define SOLE_MIANYI 3021349
#define SOLE_FANTAN 59487621 // 废弃兼容键：仅保留给老版本 Xlimon 编译使用。
#define SOLE_XISHOU 30129710
#define SOLE_CHENGZHANG 302875219
#define SOLE_NECKLACE 453919127
#define SOLE_MAN_HAT 453919146
#define SOLE_HUMAN_HAT 453919158
#define SOLE_YITAN 453919171
#define SOLE_SHENZHOU 453919175
#define SOLE_YAOGUANG 453919179
#define SOLE_YUHENG 453919181
#define SOLE_SHENGLIANSHENG 453919183
#define SOLE_SHENBEI 453919185
#define SOLE_WUSHIJIE 453919188
#define SOLE_TIANSHU 453919195
#define SOLE_KAIYANG 453919193
#define SOLE_LION_BADGE 453919191
#define SOLE_I502 453919301
#define SOLE_I503 453919302
#define SOLE_I504 453919303
#define SOLE_I506 453919304
#define SOLE_I507 453919305
#define SOLE_I508 453919306
#define SOLE_I509 453919307
#define SOLE_I50A 453919308
#define SOLE_I50C 453919309
#define SOLE_I50E 453919310
#define SOLE_I50F 453919311
#define SOLE_I50H 453919312
#define SOLE_I50I 453919313
#define SOLE_I50J 453919314
#define SOLE_I50K 453919315
#define SOLE_I50L 453919316
#define SOLE_I50B 453919317
#define SOLE_I50M 453919318
#define SOLE_I50N 453919319
#define SOLE_I501 453919320
#define SOLE_I50O 453919343
#define SOLE_I50P 453919344
#define SOLE_I50D 453919345
#define SOLE_I50Q 453919346
#define SOLE_I505 453919347
#define SOLE_I31G_TALENT_FINAL 453919348
#define SOLE_I304_SUNDIAL 453919336
#define SOLE_I40J_FINAL_DAMAGE 453919337
#define SOLE_I30B_DAMAGE_RATE 453919338
#define SOLE_I30Y_RESIST 453919339
#define SOLE_I406_TALENT_EXTRA 453919340
#define SOLE_I408_AURA_BONUS 453919341
#define SOLE_I40C_FINAL_DAMAGE 453919342
#define SOLE_ITEM_ABILITY_I20A 453919333
#define SOLE_ITEM_ABILITY_I40E 453919334
#define SOLE_ITEM_ABILITY_I50I 453919335
#define SOLE_MOSHOU_I10J 453919332
#define SOLE_MOSHOU_I10K 453919321
#define SOLE_MOSHOU_I20N 453919322
#define SOLE_MOSHOU_I20O 453919323
#define SOLE_MOSHOU_I20U 453919324
#define SOLE_MOSHOU_I21C 453919325
#define SOLE_MOSHOU_I309 453919326
#define SOLE_MOSHOU_I30A 453919327
#define SOLE_MOSHOU_I30D 453919328
#define SOLE_MOSHOU_I403 453919329
#define SOLE_MOSHOU_I405 453919330
#define SOLE_MOSHOU_I50G 453919331



#define HASH_KEY_UNIT_PET_TALENT_SOURCE 29311990 // 天赋召唤物的来源技能ID，用于独立极限伤害倍率
#define KEY_UNIT_PATHING_SOURCES 237960566 // 穿墙来源槽位掩码

#define SOLE_I40R_ABSORB 453919349 // 诡面唯一吸收
#define SOLE_I40Q 453919350 // 残篇·终焉福音唯一效果
#define KEY_UNIT_DAMAGED_DOWN_FACTOR 237960568 // 独立可逆受伤倍率，默认1
#define KEY_UNIT_ATTENUATION_BARRIER 237960569 // 衰减壁垒紧凑数组反向槽位
#define SOLE_I311_KILL_ATTR 453919351 // 杀敌属性唯一效果
#define SOLE_I31K_KILL_ATTR 453919352 // 杀敌属性唯一效果
#define SOLE_I31N_KILL_ATTR 453919353 // 杀敌属性唯一效果
#define SOLE_I40A_KILL_ATTR 453919354 // 杀敌属性唯一效果
#define SOLE_I40C_KILL_ATTR 453919355 // 杀敌属性唯一效果
#define KEY_UNIT_SJS_FINAL_TOTAL 237960570 // [异度] 圣晶石终伤加法合计，独立倍乘来源
#define KEY_UNIT_TRANSPORT_REVISION 237960571 // 托管物品栏注册及换位版本
#define KEY_UNIT_TRANSPORT_DEPTH 237960572 // 程序整理的嵌套抑制深度
#endif
