# 御三家招式特效：钢铁、重击、圣剑与冰砾

十招使用同一条真实战斗伤害链，资源不是脱离战斗的贴片演示。选择、PP、精度、道具、守住、替身、闪避以及换人由原有系统执行。scenes/playtest/ten_move_runtime.gd 只在真实目标、命中/施放或确定的字段有效时触发附加表现。编号、数值和运行时入口在 scripts/playtest/ten_move_defs.gd；优先级覆盖集中在 Roster.get_move。

- 铁尾、铁头、臂锤、蛮力、超级角击、高速旋转、急速折返、拍落走原生叶刃类软锁定突击，有跟踪转向和可打空的高度/距离边界；奔袭、受击不额外制造伤害。铁尾真尾部、铁头真头部的银蓝局部光泽按当前动作帧渲染，不替换全身立绘。
- 圣剑不是突进，也不是投射物。以施法宝可梦脚下的实际坐标为圆心，先在约 30% 的真实战斗场地上预警，白金巨剑由宝可梦身前聚光成型并完成挥斩。施法者不突进，普通移动输入在起手中锁定；若真实碰撞、击退等因素造成施法者位移，施法区域随施法者平移并重新裁切。释放方向在起手时确定，不跟随目标；目标可以走入或离开范围，面前及背后同一范围内均正常判定。边缘和角落按矩形裁切并用面积二分求解半径；判定与视觉都读取同一个 96 边离散圆盘裁切结果。场内中心、边缘和角落实测面积约 29.98–29.99%。只在挥斩阶段结束时执行一次原生物理命中；圈外敌人不受伤害。忽略对方防御/闪避能力阶级，不忽略自己命中阶级、躲避动作、守住、替身或高度差。遵循锋锐。
- 冰砾为优先度 +1 的冰属性物理非接触投射物，独立飞行与对波特效只跟真实弹体事件，不附加冰冻。
- 铁尾的破防、铁头的畏缩小标记只在原生降低能力/畏缩成功后显示；臂锤、蛮力的自降在实际击中（也可为替身）后结算。超级角击没有伪造的状态反馈。
- 高速旋转结算自己的束缚、寄生种子及己方已实现的场钉，保留敌方和不相关状态。急速折返有合法后备时才触发真正的收放，玩家选择后备；无可换精灵只结算原命中。拍落先看实体物品是否满足威力增益，再独立检查是否确实移除；替身和黏着不会显示假掉落。二级事件均防重复。
- 音频未生成新录音。十招施放与真命中均通过 scripts/audio/move_sfx.gd 引用现有 assets/audio/sfx/move_cc0 下的项目音效，冰砾对波沿用现存冰晶持续声。没有录入新音乐。音色来源分组与素材出处见项目已有的 docs/seven_move_audio.md、docs/six_move_audio.md、docs/fang_hammer_discharge_audio.md、docs/four_attack_audio.md、docs/legendary_audio.md、docs/starter_signature_audio.md 及 docs/field_moves_audio.md。

验收入口（Godot 4.8）：tests/ten_move_definitions_test.gd、tests/ten_move_runtime_test.gd、tests/sacred_sword_center_test.gd、tests/ten_move_secondary_test.gd、tests/ten_move_art_test.gd、tests/ten_move_coat_render_test.gd；生成的 GIF 使用 tests/ten_move_capture.gd 运行真实战斗。铁头演示的土台龟是兼容学习机的持有者，不是免费配招项。
