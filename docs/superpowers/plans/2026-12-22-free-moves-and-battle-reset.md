# 对战模式自由配招与本机重选复测实施计划

> 执行结果（2026-12-22）：全部任务完成并通过隔离与窗口验收；详见 [自由配招与招式池验收报告](../../正式存档验收/自由配招与招式池验收报告.md)。

> 执行 Agent 按 superpowers:executing-plans 或 superpowers:subagent-driven-development 逐项执行，使用复选框记录结果。用户本次委托编写计划，由接手者执行。最后一步涉及真实存档，只能在本机执行一次。

**目标**　初始六只仍然是 50 级，玩家可免费搭配本形态 100 级及以下的升级招式、进化、回忆、遗传及教学招式。只靠招式机才能习得的招式暂时锁定。缺专属特效时先使用通用表现。交付前重置本机指定对战档，留给用户亲自重选。

**架构**　Godot 4、GDScript、离线版本化数据、现有 JSON 存档。完整习得表判断资格，招式注册表提供战斗行为，特效层单独回退。初选、编队、存档、实战共享同一规则。关联[原始任务书](../specs/2026-12-22-player-save-onboarding-design.md)，本计划覆盖其 50 级习得上限、排除遗传与教学、起始配招不可编辑及旧档测试限制中与本次授权冲突的部分。

## 全局约束与审查重点

- 开始前读项目 AGENTS.md、养成系统.md、战斗框架.md。沿用当前竞技海报风格、896 × 640、最近邻过滤和两段文案间两个半角空格。不同玩法不串档。
- 只改正式对战的学习和配招权限。保留初始六只、特性自由选、随机性格和六项 IV、零努力值、无携带物、进化链互斥、传说及幻之限制。保持剧情学习规则、对手配置和开发试玩预设。
- 本期不开发招式机商店、定价或消耗。以后招式机须用金币购买。本期不能通过余额、预设、读档或手动填写 ID 绕过。教学指正当的非招式机习得途径，不能把制作招式机或使用招式机误记成教学。
- 五个重点回归分别是多来源误锁（任务 1）、只有旧四招导致假空池（任务 2）、调整顺序后串招（任务 3）、没有专属特效或空槽导致战斗异常（任务 4）、备份自动还原或误清剧情档（任务 5）。

**现状**　`scripts/save/initial_catalog.gd` 的 `starting_moves()` 只扫描预设 `moves/learn`，`_move_allowed_at_50()` 又拒绝遗传、教学和高等级；`_compute_eligibility()` 会把空结果标为 pending_moves。[上次资格报告](../../正式存档验收/初始伙伴资格与资料缺口.md) 记录 534 项、465 可选、34 项因招式被锁、26 传说、9 幻之。执行时先重跑基线。水箭龟预设四招都标 TM，单改等级上限解决不了。火恐龙有 Lv.54 条目可做回归。不要硬编码数量、特例解锁或给所有人塞同一招。

## 任务 1　建立按物种、形态和版本核对的完整习得表

**文件**　新增 `assets/pokemon/data/battle_learnsets.json`、`scripts/save/battle_learnsets.gd`、`tests/battle_learnsets_test.gd`。若批量生成，提交可重复运行的导入脚本和来源记录。

- [x] 测试先行。定义 `classify(routes: Array) -> String`，每条记录含 method、level（升级时必填）、来源与版本。仅对当前形态和适用版本验证过的记录判定。以下断言失败后再实现。

```gdscript
assert(Learn.classify([{"method":"level","level":100}]) == "free")
assert(Learn.classify([{"method":"level","level":101}]) == "unverified")
assert(Learn.classify([{"method":"tm"}]) == "tm_locked")
for method in ["evolution", "reminder", "egg", "tutor"]:
    assert(Learn.classify([{"method":"tm"}, {"method":method}]) == "free")
assert(Learn.classify([{"method":"tm"},{"method":"level","level":54}]) == "free")
assert(Learn.classify([]) == "unverified")
```

- [x] 按项目默认《朱／紫》及条目已指定版本逐形态核对完整习得表。保留本地招式 ID、来源类型、等级、对应版本、可定位的链接和数据修订号。缺失形态记录原因和采用的版本，不把历代所有招式无条件合并。只读上游快照不可回写。不能仅依赖原四招文本或把 TM 字符串替换成教学。
- [x] 新增 `pool_for(runtime_id: int) -> Dictionary`，按稳定 ID 合并同一招式所有途径，输出 free、tm_locked、unverified 三组及出处。任一合法免费途径即开放，升级区间 1–100，不比较个体当前等级。只有确认全为 TM 时才标 TM 专属，无法核实单列。禁止因其他物种或其他形态有免费途径而跨形态解锁。
- [x] 在项目根运行 `godot --headless --path . --script res://tests/battle_learnsets_test.gd`，验证上述断言及跨形态、空资料、重复记录、混合来源顺序无关。保存数据来源和覆盖率。

## 任务 2　解除错误资格锁，生成默认配招

**文件**　修改 `scripts/save/initial_catalog.gd`、`scripts/playtest/roster.gd`、`tests/initial_catalog_test.gd`，更新资格报告。

- [x] 新增测试：仅旧预设全为 TM、另有免费招式的候选必须能选；只有一招也能出战；专属特效缺失不影响资格；纯 TM 招式不得自动装入。先运行 `godot --headless --path . --script res://tests/initial_catalog_test.gd` 复现旧失败。
- [x] 保留 `INITIAL_LEVEL = 50`。删除以旧 `moves/learn` 非空为必要条件的校验，改查任务 1 的免费池。移除旧等级过滤函数和旧提示。提供 `free_moves(runtime_id: int) -> Array[String]` 返回完整合法免费列表；保留 `starting_moves(species: Dictionary) -> Array[String]` 只负责推荐 1–4 招。
- [x] 默认搭配按旧预设中合法招式的顺序保留，余位按已核实升级等级降序、同级稳定 ID、其余免费来源稳定 ID 补齐，去重。用户手选后不再自动覆盖。合法候选不足四招时保留空槽。免费池真为空时报告具体原因，逐一核查数据与战斗实现，禁止靠凭空赋招或冒充已购解决。
- [x] 给缺少运行时定义的免费招式补齐原始属性、分类、威力、命中、PP、效果和即时配置，接入 `Roster.get_move()`。专属特效缺失可占位；结算逻辑缺失需补齐或明确报告未完成，不能用假伤害、空操作或静默跳过充数。
- [x] 重跑资格测试和全目录审计，逐只对照旧 34 项，列出前后原因、免费池大小、推荐招式及仍缺内容。目录不变且其他资格合法时目标为 499，可用性以证据为准。保留 26 与 9 两类禁止项及进化链校验。

## 任务 3　初选和领取后均可自由配招

**文件**　新增共享 `scenes/lobby/move_editor.gd`，修改 `scenes/onboarding/creation_wizard.gd`、`scenes/lobby/player_lobby.gd`、`scripts/save/player_save_service.gd`、`tests/onboarding_flow_test.gd`、`tests/save_service_test.gd`。

- [x] 先用隔离档写失败用例：选中第 5 个以上的免费招式，改顺序、换队位、切换特性、重启草稿、领取后重新编辑；取消不得改变原四招。尝试重复、零招、超过四招、非法形态、仅 TM 注入，均应拒绝且原档不变。
- [x] 初选右侧新增“调整招式”，底部已选槽也可进入；大厅“调整编队”选成员后提供同名入口。弹层上方显示名称、等级和已装数量，左侧可按名称、属性、物理／特殊／变化和习得方式筛选。右侧显示来源、效果、威力、命中与 PP。底部为 U、I、O、P 四槽和“取消”“保存配招”。默认显示免费招式，提供“查看招式机”过滤，灰显并说明“需要招式机  后续可用金币购买”，不放购买按钮。
- [x] 单击招式看详情，“装入”填第一个空位，满四招时选目标槽替换。槽位支持移除、左右换位，移除后紧凑排列并即时更新键位。已装备标键位，不能重复。最后一招不可卸下，可直接替换。鼠标、键盘和手柄均可操作，Esc 先退出替换，再关闭弹层；未保存时确认放弃。锁队、战斗中只读。免费修改不扣金币、券或背包道具。
- [x] 初选用草稿成员键保存有序 `equipped`，成员重排时携带整条记录。最终确认允许逐只查看键位及招式，提交前再次校验。领取事务快照带上四槽，恢复时不得被推荐招覆盖。旧草稿缺字段才补推荐。领取后按个体 UID 修改，成功保存才更新展示。
- [x] `player_save_service.gd` 目前生成时调用 `Catalog.starting_moves`，读档只验证已装备属于已学。新增 `validate_loadout(runtime_id: int, equipped: Array) -> Dictionary`，权威来源是当前形态免费池。将 `moves.learned` 与全量免费池同步，`moves.equipped` 保存玩家有序子集。保留原档合法顺序，旧档失效项只在备份和显式迁移中修复，保留 UID、经验、IV、性格、特性、资产和领取凭据。不能把其他玩家的档当作可删除测试数据。
- [x] 分别运行 `godot --headless --path . --script res://tests/onboarding_flow_test.gd` 和 `godot --headless --path . --script res://tests/save_service_test.gd`，验证草稿、领取中断、读档、旧档迁移和交易失败回滚。

## 任务 4　实战与占位表现

**文件**　检查 `scenes/playtest/main.gd`、`scenes/playtest/battle.gd` 正式队伍与形态切换链，新增 `tests/formal_move_loadout_test.gd`。优先复用已有特效分发，仅在没有通用分支时新增 `scenes/playtest/generic_move_effect.gd`。

- [x] 用一招、四招与两个不同 UID 的队员分别建战斗快照。验证预期 `fighter.equipped_move(slot)` 的 ID 与保存顺序逐槽相同，空槽按键无效，切换和再战不回退物种预设。运行 `godot --headless --path . --script res://tests/formal_move_loadout_test.gd`，先记录旧行为。
- [x] 正式路径沿用 `moves.equipped` 解析，检查 `Roster.loadout(entry)` 调用点，不能把试玩默认招式或未购 TM 写回正式队伍。临时战斗变化不得持久改写阵容。
- [x] 特效优先级为专属效果、已有同类通用效果、属性色占位。近战用命中闪光，弹道沿实际弹体呈现，地面与范围用实际作用区短闪，变化招式在施术者或目标呈现。占位仅负责显示，禁止另起命中、伤害或计时。保留双方施招方属性色无描边胶囊和白字，不画远程瞄准虚线。缺专属效果不加锁。记录占位招式 ID 以便替换。
- [x] 重跑本任务测试和 `godot --headless --path . --script res://tests/player_lobby_smoke.gd`。窗口实测水箭龟、火恐龙及至少一只分支形态，确认可自选、可编辑、重进不变、U/I/O/P 的名称、PP、扣减和效果一致。对新增远程招式按 AGENTS.md 验证对角索敌、命中与起手画面。
- [x] 同步 `养成系统.md` 和原任务书的旧配招条款，必要时同步战斗框架。留存测试结果和截图。每项测试使用独立目录，不能以本机真实档进行自动化测试。逐任务仅提交本任务改动，不夹带已有改动或存档。

## 任务 5　最终一次性重置本机对战档，交还用户手测

**仅限此次用户要求。** 不把删除写入游戏、升级脚本、自动化测试或通用初始化流程。先在临时目录验证同时移除指定主备后能回到创建页，确认只删主档会触发恢复。完成上述开发、隔离测试和窗口验收后再执行以下步骤。

- [x] 核对用户实际试玩的构建包含新逻辑。用户用已有 Windows 试玩版复测时，按项目要求使用 `Windows Playtest` 原路径更新 `build/HoennArenaPlaytest-HitGuard.exe`，不另起文件名。确保游戏和测试实例已退出、无持锁写入，不强杀进程。
- [x] 在用户本机确认 `ProjectSettings.globalize_path("user://battle")`、`project.godot` 的自定义用户目录和 `player_save_service.gd` 常量一致。编写计划时 Windows 实际目录为 `%APPDATA%\Godot\app_userdata\丰缘对战 · 试玩版\battle`。路径里的中点属于实际目录名。只读检查文件，拒绝链接、重解析目录或目标不符的路径。
- [x] 本次只授权删除该目录内的 **player_save.json** 和 **player_save.json.bak**。计划核对时两者均为 7857 字节，UTC 修改时间分别为 2026-12-22 05:43:37.8979134 和 05:43:37.9024272。若发现已更换成新档或多出草稿、领取事务、其他恢复痕迹，先查明并报告，不扩大删除范围。已为空则跳过。操作前完整核对两个目标，使用 PowerShell 同一会话的 `Remove-Item -LiteralPath` 分别处理明确文件，不使用通配、递归或删除整个目录。优先删备份再删主档，任一失败即停止并报告剩余文件。
- [x] 保留 `story/`、`settings/`、旧 `town_position.cfg`、其他用户资料和项目文件。复核两文件均不存在，剧情与设置未变化，正式入口可到新建流程。不要替用户填写、确认领取或创建新正式档。交付报告明确写出实际是否已重置、保留项、可选数量和仍未解决的条目。若未完成新版本验证，先保留真实档并说明原因。

## 交付给玩家的复测步骤

启动更新后的游戏，进入训练家创建页。选择火恐龙检查 Lv.54 招式可用，再选水箭龟检查免费池，比较多来源招式和纯招式机招式。测试替换四槽、调整成员顺序，确认六只后重启，再在大厅改一次配招，进入自由对战核对实际键位。应保持初始等级 50 且无需购买免费招式。
