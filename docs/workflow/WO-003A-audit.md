# WO-003A | PARTIAL / BLOCKED — 轨 1 常驻状态只读视觉审计与拆解蓝图
**状态：视觉实录和模块蓝图已完成；能力真值/死资源组未完成。** 不是完整工单签收。真值组已通读完整工单并核对基线，随后的命令明确被用户中止（aborted by user）；按授权边界停止该组，未重试，也未分派其他代理代替被中止操作。其 DLL 元数据和资源可清理性均尚未核验。本报告如实提交已完成的两个独立组；请待用户明确重新授权真值审计后补齐。

## 0. 范围、实际分工与红线
- 工作区 `C:\Users\13531\.codex\worktrees\gs-b06-next\GeminiSilent`，分支 `wip/b06-next`，HEAD `309a403552e4a6b100bf9a2b696aea429be3eb75`。完整阅读 `work/dispatch/WO-003A.md`；本单只读，不实施后续 WO-003B。
- 全部真实工作由独立 `gpt-6.2-astra / ultra` 完成：`wo003a_visual` 视觉、`wo003a_truth` 真值与资源审计（中止）、`wo003a_blueprint` 模块蓝图及回执汇总。Dot 本体为编排总控。
- 交付为三张捕获及本回执、独立蓝图日志。工单允许的 ignored 目录写入审计成果，未修改任何 Git tracked 业务文件。核对 HEAD 和 tracked status 干净；没有提交/推送、main、发版、PCK、Steam mods 部署、已安装游戏启动、原游戏资产导出或反编译；无隐藏内容剧透。
- 以下视觉是**真实 Godot 4.5.1 + Spine 4.2 扩展渲染的现有模组资源/逻辑的孤立战斗审片机位**，非游戏完整实装联机、非示意图生成、非逐帧性能验收。原版数值/能力类兼容性仍属被中止的真值组范围。

## 1. 真实 GPU 拼板与证据
|工作树相对路径|尺寸|字节|SHA-256|
|---|---|---:|---|
| `work/dispatch/captures/wo003a_silent_powers_p1.png` |1920×3120（3列6行，18×640×520）|1343501|97CB4DC7566B06A1E6177424BC2C9C71564A452791AC00D9E1C5E2480B25B1CF|
| `work/dispatch/captures/wo003a_silent_powers_p2.png` |1920×3120（17状态+待机）|1746409|C174AE6631095C376EFA7D53E288FD26F30F4F4060738EA116FA90F24E5E3DC0|
| `work/dispatch/captures/wo003a_multibuff_combos.png` |1600×1920（2列3行，每格800×640）|866698|45CEDDEED2483135DA4CF800D226A07505D331E5445D13CB3FE392A23DB74E1D|

三件已实际落盘，独立视觉组已目检、复读；汇总代理再次核对长度和 SHA。图中文字、边框及为小特效选取的最强区域 2× 放大窗为审片排版，不是额外游戏特效；每格原生主画面 640×400 像素，组合格同源分辨率，非合成不同状态伪装为同屏。

**证据位置/方法。** 独立 GPU 沙盒 `C:\Users\13531\AppData\Local\Temp\GeminiSilent-WO003A-visual-309a403-V1\`。其中 `output/metrics.json` 为既有量化结果（37,788 B，SHA-256 `4B905B9A86556AC170EF0B0A0D2AB51676F2E250CFEEEBB40B30B46B59FD3DB2`）；`full.log`、`control.log`、`mask.log`、`metrics.log`、`boards.log`、`import3.log`，以及 `raw/evidence.json` 记录每个真实采样的状态注册、相位、骨点与可见性。夹具/算法 `project/audit_gpu.gd`、`control.gd`、`solo32.gd`、`metrics.py`、`poster.py`，在独立目录而非业务仓库运行。此处给路径供总控立即检查；临时目录不保证永久留存，三张工作树捕获与本报告才是工单点名交付。

- 真实运行 Godot 4.5.1 stable mono f62fdbde1、OpenGL 3.3、NVIDIA 610.88，RTX 4070 Ti、gl_compatibility；隔离重导入 `hakimi.atlas`、`hakimi.spine-json`（骨骼标记4.2.43），实例化 SpineSprite。三份脚本副本与同一工作树源 SHA 一致：director `5B98374AEB9E433C54E0AA624C6543220F48940C9E0BD0D1F7457B89E259170F`，cinema_auras `3F424FF352E0C82A6D780827CEECF6A7CE13DCC6D7F770DAA784D24771C29288`，constellation `7820D4D9AA911A5D55DCF700587866638BC5140C4FCBC52DCD7184A1AF75B721`。
- `idle_loop`、quality tier 2、人工固定暗星夜背景、同源骨骼倍率0.29、相机320/328锚点，固定 seed 309403、眼跟踪关闭、手动 step 1/60 秒共96步至1.6秒。按实际生产 `sync_active_powers` 入口注入单态/组合快照并检查归一化活动 ID 与计数。诸如 footwork←DEXTERITY、abrasive←THORNS、dodge_and_roll←BLOCK_NEXT_TURN 来自模组映射；bullet_time 通过 notify_bullet_time_cast 后 NO_DRAW 的现有变体，非凭空创造游戏 Power（这些是**模组源代码路径与孤立fixture触发证据，不是 sts2.dll 枚举结果**）。所有35项均注册并有正像素差异。
- 主条件 82 项 = 1待机+35单态+6组合+6同组合保持至3.2s+32逐项撤除+2重复；各自独立创建 actor，重放确定性时间。full/control/mask 主调用日志均 DONE n=82 failures=0。图像量化采用关闭环境颗粒的 clean 帧；拼板原帧保留真实画面，静止后捕获。去掉 constellation 后层与 worn trim 的同姿态 body 对照帮助分离姿态与绘层。重复 idle 和 accuracy 原帧完全一致；35单态和6组合的控制体像素一致性交叉检查通过。
- **总差 Δ12/Δ32**：max(|R-R0|,|G-G0|,|B-B0|)≥12 或≥32（0–255），比较纯待机 clean，同机位同相位；含状态造成的姿态变化。**绘层差 P12/P32**：与同一状态、同实际姿态的仅关闭后层/前饰 body 对照；不把姿态变化算进这项绘层面积，也不要把总差减绘层差解释为精确姿态面积（像素集合重叠）。例如 burst 总差12251但直接绘层945，证明仅看总差会高估特效本身。
- **面部**：依据 Spine 当前可见脸槽（脸底、微表情、眼白/虹膜/眼睑/口/眉）对照 mask，像素 maxΔ≥4 得到 609–628 个实际像素的面部 ROI；从同姿态 full clean 对比 body 的 RGB 三通道峰，遮挡率为 maxΔ≥12 的 ROI 比例。不是固定矩形，也不把合法头部姿态变化当遮脸。该 mask 不包含全部头发、猫耳、颈部和外部 UI，不能宣称全身全时段零遮挡。
- **近白/白曝代理指标**为 R、G、B 均≥245 的像素在 640×400 全帧的比例；newwhite 是相较待机新出现的近白像素，近白不等于过曝损坏。尤其 0.00430% 等值是稀疏样本，不能用它代替肉眼审片。
- **撤除可辨识度**：每组合保持至3.2s为对照；另一趟在1.6s撤去目标并演进至3.2s。对照相同 final phase 计算全图改变量和绘层改变量，按 8×8 block 的带符号 RGB 变化形成单位向量；与同为3.2s的单态模板作 cosine（全图与绘层各0.5权重；不是置信概率）。比较**组内 Top1** 和全35排名，包含整个共享载体随撤除而重新布局的影响。不是人眼识别率、分类真值或玩法断言。
- 颜色、像素计数和覆盖率皆来自单一战斗机位/相位，不是全时段动画采样、实装战斗 HUD、四席压力或持续帧率结论。接触左边界者需要在实际视口宽度变化时另验。

### 1.1 全35单开与待机逐项数据
阈值定义见上，表中数字为原始 640×400 采样像素；ROI 峰值单位 8bit RGB。P90半宽是绘层差≥12 的像素至背景距离变换的90百分位，仅供判断细线/窄厚度，不是外接框宽度。

|编号 / ID / 中文|Δ12|Δ32|P12|P32|P90半宽(px)|脸ROI n / 侵入率 / 峰|近白(px/%)|新增近白|
|---|---:|---:|---:|---:|---:|---|---:|---:|
| S01 `abrasive` 磨蚀／荆棘|30066|24682|29920|24676|24.52|620 / 0.00% / 0/0/0|4 / 0.00156%|1|
| S02 `accelerant` 触媒|13212|8927|1287|1068|7.07|621 / 0.00% / 0/0/0|1 / 0.00039%|1|
| S03 `accuracy` 精准|10239|6363|1020|827|4.47|609 / 0.00% / 0/0/0|6 / 0.00234%|6|
| S04 `afterimage` 余像／残影|9153|8747|9153|8747|27.66|620 / 0.00% / 0/0/0|4 / 0.00156%|1|
| S05 `anticipate` 预判|811|453|811|453|3.61|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S06 `blur` 残影／模糊|19800|12658|7366|4662|10.63|616 / 0.00% / 0/0/0|0 / 0.00000%|0|
| S07 `bullet_time` 子弹时间|1601|1484|1601|1484|8.06|620 / 0.00% / 0/0/0|6 / 0.00234%|3|
| S08 `burst` 爆发|12251|8135|945|393|6.4|622 / 0.00% / 0/0/0|10 / 0.00391%|10|
| S09 `corrosive_wave` 腐蚀波|1270|1168|1177|1083|5|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S10 `dodge_and_roll` 闪躲翻滚|6669|4306|6529|4291|11|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S11 `double_damage` 双倍伤害|6362|3898|6222|3883|11.18|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S12 `draw_cards_next_turn` 下回合抽牌|727|132|727|132|4.47|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S13 `energy_next_turn` 下回合能量|1374|832|1374|832|13.92|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S14 `envenom` 涂毒|12693|8562|1236|898|5|621 / 0.00% / 0/0/0|1 / 0.00039%|1|
| S15 `fan_of_knives` 刀扇|11769|7839|837|677|5|617 / 0.00% / 0/0/0|1 / 0.00039%|1|
| S16 `footwork` 灵动步法|5150|4593|5151|4593|14.42|620 / 0.00% / 0/0/0|9 / 0.00352%|6|
| S17 `free_skill` 免费技能|766|408|766|408|5|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S18 `infinite_blades` 无尽刀刃|11933|8021|1001|859|8.06|617 / 0.00% / 0/0/0|0 / 0.00000%|0|
| S19 `intangible` 无实体|7549|4754|7409|4739|10.63|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S20 `master_planner` 谋划专家|28115|23006|18015|16220|27.46|623 / 0.00% / 0/0/0|1 / 0.00039%|1|
| S21 `nightmare` 夜魇|2665|1289|2665|1289|11.05|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S22 `no_draw` 无法抽牌|220|77|220|77|5.83|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S23 `noxious_fumes` 毒雾|21753|15510|9828|7651|20|621 / 0.00% / 0/0/0|1 / 0.00039%|1|
| S24 `phantom_blades` 幻影之刃|13014|8873|2091|1714|5.39|617 / 0.00% / 0/0/0|1 / 0.00039%|1|
| S25 `retain_hand` 保留手牌|7190|4223|7050|4208|10.77|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S26 `serpent_form` 群蛇形态|38378|31592|38233|31585|20.1|620 / 0.00% / 0/0/0|4 / 0.00156%|1|
| S27 `shadow_step` 暗影步|17501|10815|6211|3903|11.18|618 / 0.00% / 0/0/0|0 / 0.00000%|0|
| S28 `shadowmeld` 融入暗影|8300|5537|8161|5522|11.18|620 / 0.00% / 0/0/0|3 / 0.00117%|0|
| S29 `sneaky` 鬼祟|40248|31089|30092|24810|24.33|618 / 0.00% / 0/0/0|1 / 0.00039%|1|
| S30 `speedster` 速行者|41390|32135|30118|24887|24.33|616 / 0.00% / 0/0/0|1 / 0.00039%|1|
| S31 `the_hunt` 狩猎|14681|13190|14681|13190|24.35|620 / 0.00% / 0/0/0|4 / 0.00156%|1|
| S32 `tools_of_the_trade` 必备工具|20789|19368|20789|19368|31.4|620 / 0.00% / 0/0/0|4 / 0.00156%|1|
| S33 `tracking` 跟踪|26538|21762|18031|16512|28.28|609 / 0.00% / 0/0/0|1 / 0.00039%|1|
| S34 `well_laid_plans` 计划妥当|29758|24683|19658|17897|36.67|623 / 0.00% / 0/0/0|1 / 0.00039%|1|
| S35 `wraith_form` 幽魂形态|40328|31151|30197|24869|24.76|618 / 0.00% / 0/0/0|1 / 0.00039%|1|
|REF `IDLE_BASELINE`|0|0|0|0|0|620 / 0.00% / 0/0/0|3 / 0.00117%|0|

**已证实优先问题与视觉审片建议。** 全35均有非零变化，但身份强弱相差极大。以下是现状审片对应证据，并非修改/美术定稿。
- 最弱、需优先意象确认：no_draw 220像素/P32=77，画面只见很小一点；draw_cards_next_turn 727/P32=132，几颗暗小星；free_skill 766/P32=408，小型卡片状标记；anticipate 811/P32=453，脚边细环状笔触。anticipate 叠压后亦近乎消失（仅26差像素/2个强差），是最明确可复现问题。
- 其它**低绘层面积**（本报告只作描述性筛选 P12<1500，共12项，非验收硬门槛）：accelerant、accuracy、burst、corrosive_wave、energy_next_turn、envenom、fan_of_knives、infinite_blades，加上前述四项。accuracy、burst、blade 组和两种毒瓶标记常由角色动作带来较大总差，却只有约800–1300量级的真实独立笔绘（以表中精确 P12 为准；fan_of_knives 为837，burst 945，accuracy1020）。energy_next_turn 是孤立小金星，corrosive_wave 小水滴/窄光带；nightmare 虽2665像素仍是较小远浮标记。
- 审片具体外形：anticipate/footwork 的细环、bursts 的星点；draw_cards_next_turn/free_skill/能量、nightmare 的小型平面图案和计划纹章建议 Gemini 判定能否承担本次要求的独立意象。blade（fan/infinite/phantom）腰侧刀套或细刃彼此相似；accelerant/envenom/corrosive 依共享瓶/滴液/刃；不是每个 Power 各自独立舞台。
- 较强背景但**身份相同载体风险**：abrasive、sneaky、speedster、wraith_form 都呈大幅紫色流布/山川卷；tracking、master_planner、well_laid_plans 使用相似织景。blur、dodge_and_roll、double_damage、retain_hand、intangible、shadow_step、shadowmeld 有共同紫色足底/水岸薄层。像素多不保证 distinct。群蛇蛇体、毒雾绿色烟、必备工具纸船与部分主要意象更具外观特征，应由 Gemini/用户择保留或重绘。
- 所测1.6s各单态和组合，脸部直接绘层 RGB 峰均0/0/0，侵入率0%；不得据此宣称实装姿态、发耳、所有 VFX 均零侵入。serpent_form 单态、五旗舰组和十二态组的绘层 bbox 接触左 x=0，说明有视口边缘触碰（不能从单臂图证明画外被裁掉多少）；具体边缘是后续构图/视口检查重点。整体没有大面积达到近白阈值，但此结论限定该阈值与帧。
    
### 1.2 六组同时叠压
|组 / 同时活动状态|Δ12|Δ32|P12|P32|脸ROI n / RGB峰| near-white px / %（新增）|组内 Top1|
|---|---:|---:|---:|---:|---|---|---:|
|C1 `accuracy`、`phantom_blades`、`footwork`|17415|12916|7233|6467|616 / 0/0/0|10 / 0.00391%（10）|3/3|
|C2 `afterimage`、`footwork`、`anticipate`|12671|12013|12671|12013|620 / 0/0/0|6 / 0.00234%（3）|2/3|
|C3 `noxious_fumes`、`envenom`、`accelerant`、`corrosive_wave`|22354|15949|10934|8391|620 / 0/0/0|1 / 0.00039%（1）|4/4|
|C4 `well_laid_plans`、`tools_of_the_trade`、`master_planner`、`blur`、`dodge_and_roll`|52484|43220|41387|36058|612 / 0/0/0|4 / 0.00156%（4）|4/5|
|C5 `wraith_form`、`serpent_form`、`nightmare`、`bullet_time`、`burst`|55368|44739|44622|37344|628 / 0/0/0|11 / 0.00430%（11）|2/5|
|C6 `serpent_form`、`wraith_form`、`accuracy`、`fan_of_knives`、`infinite_blades`、`envenom`、`noxious_fumes`、`accelerant`、`footwork`、`abrasive`、`well_laid_plans`、`afterimage`|64330|53041|56051|47925|622 / 0/0/0|2 / 0.00078%（2）|6/12|

在全部32次撤除中，组内模板 Top1=21/32，全35模板Top1=18/32；不等于 65.625% 人眼识别率。最高近白=11/256000 px=0.00430%（C5）。脸部直接绘层峰全部0，非跨帧持续指标。

### 1.3 同相位3.2s 逐项实际撤除（32/32）
|组|撤除 ID|Δ12|Δ32|绘层Δ12|组内排名|全35排名|cosine(目标)|组内最佳|全35最佳|组内最佳 cosine|
|---|---|---:|---:|---:|---:|---:|---:|---|---|---:|
|C1|`accuracy`|8721|5401|460|1/3|2/35|0.0272|`accuracy`|`burst`|0.0272|
|C1|`phantom_blades`|10899|7459|2170|1/3|1/35|0.5950|`phantom_blades`|`phantom_blades`|0.5950|
|C1|`footwork`|8120|7239|8120|1/3|1/35|0.9465|`footwork`|`footwork`|0.9465|
|C2|`afterimage`|13783|12117|13784|1/3|11/35|0.3258|`afterimage`|`tools_of_the_trade`|0.3258|
|C2|`footwork`|14218|11034|14218|1/3|11/35|0.1717|`footwork`|`tools_of_the_trade`|0.1717|
|C2|`anticipate`|26|2|26|3/3|24/35|0.0000|`footwork`|`fan_of_knives`|0.0870|
|C3|`noxious_fumes`|11643|7464|8918|1/4|1/35|0.7205|`noxious_fumes`|`noxious_fumes`|0.7205|
|C3|`envenom`|3394|1488|675|1/4|1/35|0.1733|`envenom`|`envenom`|0.1733|
|C3|`accelerant`|4176|2276|1451|1/4|1/35|0.4757|`accelerant`|`accelerant`|0.4757|
|C3|`corrosive_wave`|3326|1397|601|1/4|1/35|0.3870|`corrosive_wave`|`corrosive_wave`|0.3870|
|C4|`well_laid_plans`|15005|6756|12070|1/5|1/35|0.2605|`well_laid_plans`|`well_laid_plans`|0.2605|
|C4|`tools_of_the_trade`|20379|11469|17444|1/5|1/35|0.3595|`tools_of_the_trade`|`tools_of_the_trade`|0.3595|
|C4|`master_planner`|12381|5178|9446|3/5|25/35|-0.1046|`blur`|`no_draw`|-0.0383|
|C4|`blur`|14562|8314|4406|1/5|1/35|0.5612|`blur`|`blur`|0.5612|
|C4|`dodge_and_roll`|5550|2090|2624|1/5|1/35|0.5656|`dodge_and_roll`|`dodge_and_roll`|0.5656|
|C5|`wraith_form`|38419|22384|30226|3/5|22/35|-0.0417|`nightmare`|`no_draw`|-0.0127|
|C5|`serpent_form`|40166|27145|39122|1/5|1/35|0.4742|`serpent_form`|`serpent_form`|0.4742|
|C5|`nightmare`|6617|4160|5597|3/5|21/35|-0.0933|`burst`|`energy_next_turn`|-0.0078|
|C5|`bullet_time`|3943|1993|2923|3/5|17/35|0.0704|`wraith_form`|`no_draw`|0.2357|
|C5|`burst`|11631|6994|3282|1/5|1/35|0.6858|`burst`|`burst`|0.6858|
|C6|`serpent_form`|30878|18413|30876|1/12|1/35|0.3409|`serpent_form`|`serpent_form`|0.3409|
|C6|`wraith_form`|30437|13011|22759|2/12|4/35|0.1023|`accuracy`|`accuracy`|0.2662|
|C6|`accuracy`|24461|9189|19455|1/12|1/35|0.1895|`accuracy`|`accuracy`|0.1895|
|C6|`fan_of_knives`|18630|6230|18630|4/12|13/35|0.0169|`abrasive`|`double_damage`|0.0409|
|C6|`infinite_blades`|19325|6694|19325|1/12|1/35|0.1827|`infinite_blades`|`infinite_blades`|0.1827|
|C6|`envenom`|19230|6497|19230|4/12|13/35|0.0096|`abrasive`|`double_damage`|0.0365|
|C6|`noxious_fumes`|27441|12566|27441|1/12|1/35|0.6477|`noxious_fumes`|`noxious_fumes`|0.6477|
|C6|`accelerant`|19799|7214|19799|1/12|1/35|0.3250|`accelerant`|`accelerant`|0.3250|
|C6|`footwork`|20547|7230|20547|3/12|13/35|0.0331|`abrasive`|`anticipate`|0.0570|
|C6|`abrasive`|19219|6634|19219|1/12|1/35|0.0889|`abrasive`|`abrasive`|0.0889|
|C6|`well_laid_plans`|34252|19054|27273|2/12|7/35|0.0093|`abrasive`|`double_damage`|0.0114|
|C6|`afterimage`|22135|7786|22134|11/12|34/35|-0.0191|`abrasive`|`sneaky`|0.0721|

**各组具体风险清单（不把近似模板名次当肉眼标签准确率）：**
- C1 飞刀核心：3/3组内首位，accuracy 目标 cosine 仅0.0272、绘层撤除460，且全35被判作 burst，腰侧独立细标仍弱；phantom_blades 与 footwork 相对更明显。
- C2 历史低差异：afterimage 与 footwork 组内首位但各自全35第11；anticipate 撤去仅26像素，Δ32=2，组内末位/全35第24、cosine0，近乎失读。
- C3 剧毒：4/4，但 envenom 直接绘层撤除675、corrosive_wave 601，都弱于毒雾8918；图为共享毒气/瓶/毒刃而非四个独立强意象。
- C4 奇巧防御：master_planner 组内第3、全35第25、目标 cosine−0.1046，大范围变化仍无法对上自身模板；共同织景、纸船/纹章有竞争。
- C5 五旗舰：serpent_form、burst 2/5首位；wraith_form、nightmare、bullet_time 均第三。群蛇外形强，其他意象容易被共享背景吞没；边界接触，11近白像素而非大片白曝。
- C6 十二态：6/12首位（serpent_form、accuracy、infinite_blades、noxious_fumes、accelerant、abrasive）；wraith_form、fan_of_knives、envenom、footwork、well_laid_plans、afterimage 六态模板混淆。afterimage 组内第11/12、全35第34、cosine−0.0191。即使撤除较大面积，仍有大量共同织物/毒雾/刀具重排，未证明12个独立读形。左边界接触。此单没有证据支持“额外强化一定改善识别”，待用户意象确认。
    
## 2. 能力真值与死资产 — BLOCKED / 未核验
- 独立组 `wo003a_truth` 仅完成工单读取及 HEAD/工作树确认，执行后续只读操作时收到明确的用户中止；没有完成 `sts2.dll` 元数据枚举，也没有完成 `vfx_hd` / `shaders` 生产所有引用、动态路径、测试引用、大小及 sidecar 审计。
- 本回执的“35单态”“34 IDS 基础映射值 + bullet_time 显示变体”“29 CHARMS”“31开场白名单”仅为代码与视觉注册契约证据，**不得**用来断言 DLL 对应类存在、版本能力真值完整、名称一致、新版遗漏项、不可能触发或无色覆盖完整。
- 暂不列制品为“死资源”、“安全删除”、零生产引用或可节省多少字节；已有模块 preload 清单也不等价于零引用审计。工单要求的 DLL 缺口及死资产完整清单为**未交付项**，待用户正式重新授权后由独立真值代理按原工单继续，不能拿旧版本文档或猜测填充。
    
## 3. 源码拆解蓝图（独立组核验）
完整独立日志 `work/dispatch/logs/wo003a_audit/wo003a_blueprint.md`（25,079 B，SHA-256 `552FB880AFFD031F57EFF3FE0CF0D483882086134A1EF7D960DA74D235B9C92A`）。以下直接附其全文，作为可执行迁移计划/硬契约记录；未实施真实模块拆分。



## 模块化审计：在不改变画面的条件下拆分
**范围及证据。** 本节只读审查，未实施拆分、未创建/挂载/验证任何 PCK、未启动游戏。基线 `wip/b06-next@309a403552e4a6b100bf9a2b696aea429be3eb75`，入口 `godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation.gd`（221,841 B；SHA-256 `7820D4D9AA911A5D55DCF700587866638BC5140C4FCBC52DCD7184A1AF75B721`；UID `uid://bydel40rtbtvg`）。以该源文件原始行号为准。实际是 5,247 行，164 个顶层普通函数，加上 3 个顶层静态天空工厂和 1 个内类方法，共 168 个定义，不是漏查 4 个。176 个顶层实例字段、3 个静态网格字段、内类 9 个字段；71 个顶层 const，29 处 preload（27 PNG、1 GDScript、1 Shader）。`test_status_effects.py` SHA-256 `29EB1D7FA0B8F0927AC900A0CEFB000722E6E2584E951D5877B6D0669EF9A6D1`；使用项目工具链 Python 直接运行 `-B tests/StatusEffects/test_status_effects.py`，35/35 通过，退出码 0。该数字不是 GPU 或全项目回归成绩。
    
### 现有数据流与实际耦合
1. Director 创建 `HakimiCinemaAuras`，经 `setup_auras` 将 Costume 放在后层，又把 `HakimiWornTrim` 放到独立前层；原脚本初始 scale=3、线性 mipmap、默认隐藏。骨骼 world 坐标除 3 转为布景坐标，给角色 Shader 的 `cue_face/cue_center` 再乘 3。禁止把它和营火 264px 标尺混用。相机/同排位置、前后层和角色材质分别属于不同节点。
2. `hakimi_cinema_auras.gd:4–189` 才是真值归一化和淡入淡出所有者。34 个原始 IDS 键与 29 CHARMS 构成 63 个基础游戏映射（不是 35 个原生 ID）；局部 `PARTS` 有 35 项，是 34 映射值加独立显示变体 bullet_time。保留别名、no_draw 回合 latch、visible.* 可选项目、同 ID 数量累加、永久集合与淡出移除。31 个选项开场是卡牌提示，不是 31 个必然可见常驻，不能用 cast 伪造状态。HUD 和玩法不属于 renderer。tier 0/1/2、3 项后强弱分组削峰、指数淡化 `1-exp(-6.5*dt)` 与残差<.0015 最后吸附均由 Auras 保持。
3. `observe:345–373` 的优先序是 PARTS → CHARMS → 本帧额外键；先调用 `_start_signals/_notice`，后复制新 counts 和清理过期手势，然后改变 lead/age。不要排序字典。集合变化、实际获益 `on_benefit:1632`、开场 `cast_card:1911`、视觉淡入已经是四条不同事件流，不能合成一条。CHARMS 并非有 29 个独立节点。九个 FAMILIES 参与选择载体和强调，BRIEF/VARIABLE、衣料状态、刀鞘/药瓶/船纹等叠加合成；输入和视觉结果不是一一等价。
4. `advance:438–550` 每个 dt 单次：记录时钟和画质 → 更新清场、强调、信号、药滴、音符样视觉提示、冷却/闪烁、cast 舍弃 → 读取当前 Spine track、调用手势调度 → 根据 alpha_changed 更新服装（含最后吸附帧） → 后层/前饰可见性 → 角色活骨位置 → 更新 chart、落脚因子、请求重绘。前一帧的 `_show/_chart`、当前手动时钟与 early return 顺序不能“顺便优化”。tier 0 并非绝对不画：空翻和倒药在特定阶段走 `_cue_only` 原生动作衬托。过载状态的 `_crowd`、`_major`、`_close_silk` 与 `_chart_dirty` 不是可删除重复数据。
5. 后层 `_draw:2761–2813`：先走 cue-only 短路，常规按衣料/深景/月 → 岸 → 紧队形挂饰或帆/边/刀/瓶 → 短时信号 → **在批处理边界 flush** → 刺绣 → 非紧队形的药方/药瓶/蛇/河/书/脚步 → 获益回响 → 开场 → 局部角色状态 → 倒药/翻身/星点。不要按纹理重排。前层 `_dress:3359–3404` 由 _trim.draw 单独触发，捡星 → cue-only 退出 → 水岸前景、披风、刀具/玻璃、手持开场、蓄能双星。`_wash` 是 145×145 的渐变图集，湿笔、盘、顶点色三角和 glow 依画家顺序合批，不是所有艺术操作的统一缓冲。保持原 flush 及目标 Canvas RID；`_brush_cursor` 每帧归零，`_indices.size()>2048` 才清索引缓存；恢复每次 draw_set_transform。背面与前饰不应各实例化一套星空静态网格或换两个计时器。
6. 队形 `set_party_layout:1937` 与查询 `2573–2593`：当前后间距均非正，解除后层 material；否则以 `hakimi_party_edge.gdshader` 的 bounds/center 和 42 单位软裁切工作。rear<243 且>0 用紧队形，ahead<344 且>0 上挂；侧向跨度另用 189–359。前饰不是后层的同一个绘制目标；不得把裁切应用到未经授权的整角色。原生开场另以活眼锚点限位。
7. 角色手势和 Spine 恢复：`attach_rig:3440` 将 before_animation_state_apply → _restore_pose，before_world_transforms_change → _respond；先复原 _turns 内属性/附件以及 _rest 内旋转，再让本帧既有动画 apply 后加姿态，不能用 _process 替代。只有真实 idle 才进 stance/gesture；另有空翻容量、非专属施法隐藏附件和不可见情况下早退的分支。保留 `_pending/_acting/_signals_now/_gesture_age` 与 0.052 起步、1.42 等待上限及卡牌打断。多实例不共享活骨引用。Director 退出中后层及含 worn-layer 的 _vfx_layer、控制器分别释放；front 是 sibling 树，不能假设跟随 Costume 先后释放。不要更换 owner、挂第二套 Spine 信号或留强引用环。

### 六模块方案（门面也计入六个）
|代号 / 候选脚本（全部放 scripts/ 一层）|原函数实现数|职责、输入输出及状态归属|
|---|---:|---|
|F / **保留** hakimi_constellation.gd 和 UID|11|唯一 Node2D 门面；唯一时钟入口、事件排序、原两路 draw 调度、前饰实例和 material/Shader；保留外部 API/property 转发器，不增宿主场景节点，不把 façade 当 helpers 的存储指针。|
|S / hakimi_constellation_state.gd|41|每角色一个 RefCounted 状态对象。承载原时钟、快照、上帧累积和 pose/布局可读值；提供 weight/lit/packed_party、脚点/药瓶/刀锚读取与无副作用查询。以有类型字段分区，跨域量单一所有者；可变缓存传引用并区分只读，不逐帧 duplicate 全表。|
|P / hakimi_constellation_paint.gd|24|低层 Canvas 笔刷、索引/UV/几何缓冲、共享器物绘制原语。用显式目标 Node2D/RID，在原 draw 回调内提交；不创建绘图节点。梯度、笔刷缓存和临时数组每角色分开，纹理 Resource 共享。|
|W / hakimi_constellation_wardrobe.gd|59|后景织物、水岸/船/瓶/刀、9 家族与紧队形挂饰、常驻特效、前饰。入口按画序保留各 pass，不追求一次 draw 全部；_pleat/_hip_socket/_focus 给开场用于定位。S 含帧输入，P 为绘图依赖，W 不引用开场和手势。|
|O / hakimi_constellation_opening.gd|17|卡牌开场和非状态 cue（31 映射、前手持、倒药、翻身星空、蓄能双星），不拥有常驻真值。需要 W 的少量定位与 P 的原语；三幅类级天空网格在唯一脚本级初始化，固定随机种子 90276，保持原前后景和所有 early-return。|
|G / hakimi_constellation_gesture.gd|16|Spine 姿态、短手势排队、真值消失/外部打断、恢复附件和骨轴；由 F 管理 connect/disconnect，持有本实例恢复栈，输入 S，输出同帧附加姿态；不改角色轨道/动画事件或游戏真值。|

**依赖与反向兼容。** F → O/W/G/P/S；O → W/P/S；W → P/S；G → S；P → S 或仅接收其值；S 不依赖 F/G/O/W/P。拆分后的子模块不 preload 上层、不开反向 Callable 到 F；F 在原位置传入本帧需要的 canvas、数值、状态与前后绘制目标，避免隐性循环。原函数体跨域调用静态扫描结果符合上述方向（详见逐项表）；动态信号、运行时反射和数据可变性另列，勿把文本扫描当编译证明。F 保留 `attach_rig/observe/advance/on_benefit/cast_card/reset_opening/set_party_layout/reserve_cast_space/light_costume/current_lead/cancel_emphasis/scabbard_at/allow_ward_echo/ward_at_rest/neutral_card_cast/_forget_gesture`，并保持 _cast、_rear、_remaining、_clearance 与 Node 的属性读取。S 内可存权威值，由 F 的 getter 或保留原权威字段适配，不做双写。原 `PARTS/CHARMS/FAMILIES/OPENINGS` 的 JSON 字面量先留门面，避免测试对 typed alias 失败；依赖其数据时由 F 一次性传入 S/O/G，不得反向 preload F；后续若迁移常量，在同一隔离变更中把断言明确指向新权威源并保留 Costume.CHARMS 公共别名。禁止维护两套常量。
    
### 已发现的源文本和运行时硬契约
* `tests/StatusEffects/test_status_effects.py:36,354` 是仓库 tracked 代码里两处直接按文件名读取源文本的测试。查遍 46 个 tracked 测试目录文件，以及工作树 tests 内 36 个 .cs/.gd/.ps1/.py 非生成源码（排除 bin、obj、.godot、__pycache__）。**不是只有文件名**：
  * L20–29 `constant()` 依赖 `^const KEY\s*:=\s*` 与随后的 JSON 解码，不识别 `Catalog.PARTS`、GDScript 字典表达式等。L1037–1046 断言游戏名集合=63、PARTS 是 IDS.values ∪ {bullet_time}、no_draw 不替换、每一 PART/CHARM 在 FAMILIES 唯一且共64。L1049–1056 提取 PowerOpeningPatch.cs 中 31 个卡名，须与 OPENINGS keys 完全一致，目标在 PARTS/CHARMS 中。须保留原断言/样本，不降低基线。
  * L353–358 的 R22 天空区间以 `# R22 sky` 到 `func _passage()` 原始字符串定位；必须出现 _sky_reach()、_sky_cloud(true/false)、_sky_grains()，禁止 NIGHT、mantle、load( 和 draw_texture。O 迁移时连同真工厂/初始化器/调用区块迁移，在同一切片针对新权威文件执行**完全相同**的断言，另测 F 确实委派 O；不能保留注释或死 stub“骗绿”。若暂不允许同步测试，R22 整块先原位保留。
  * L1058–1061 `scripts.glob("*.gd")` 仅一层检查 `preload("res://gemini_silent/...")` 文件存在，不保递归子目录、动态 load、引号变体、运行时可编译/PCK 内存在。因此选择平铺命名；另加 manifest/DAG+实际 ResourceLoader 入口测试，不能只靠这个 glob。
* `tests/CardTransitions/PoolCoverage.gd:95–112` **不是源文本测试**，但直接读 `stage._auras_ctrl._constellation`，调用 advance/reserve_cast_space 并读取 _remaining/_clearance：负值无效、短请求保留较长值、反复限0.67s、场景过渡回0、tier0 忽略。在转移状态前保留这些现有探针。其它集成测试可能覆盖场景间接结果，不能以“无字符串引用”断言无影响。
* 生产：`hakimi_cinema_auras.gd:4,41,51,75–78,113,149–152,189,193–195,211–248` 路径/类型/CHARMS、调用 _forget_gesture、直接读取 _cast；`hakimi_cinema_stage_vfx.gd:853–855,1387–1392` 动态读取 _constellation 再 reserve_cast_space / 查询 _rear，另经 Auras.scabbard_at 获取刀鞘。Director.setup、每帧 update_auras、Shader rim 时序、退出层级（director:251–255,364–369,1941–1945,2051–2052,2143–2168）保持不变。仓库未发现第二份被生产加载的同名实现。
    
### 迁移、回滚与验证门禁（均为未来步骤，非已实施）
1. **锁基线。** 从 309a403 的真实 Spine 4.2 / Godot 4.5.1 冷副本冻结 35+idle、6 组全量/逐项撤除、开场 31、无色 29、tier0/1/2、单人/近距/前后邻、动态可见状态注销、cast 中断/清场与10次退场。固定骨骼轨、随机种子、时间步、设备、分辨率、背景和色空间；记录数值/基准帧及时间、draw calls、显存等，任何尚无基准的指标先测旧版。不能把相似帧或 1.6s 单帧等价于整个动画不变。
2. **先抽 S 与 P 的叶函数。** F 暂留所有字面契约和公共 API；按领域逐段移转状态/缓存所有权，每次只抽一个垂直切片，F 注入只读数据或明确借用引用；确保 typed arrays、字典遍历次序、枚举优先级、wash flush、顶点顺序/RID/transform 和 _Brush 对象数不变。先后独立提交/回退应由下一单授权，本单无提交。
3. **再抽 G，后抽 W，最终抽 O。** G 用录制的 Spine callback 顺序和 apply 前后快照双向比对；W 首先替换一张载体、再迁移同画序的相邻分支；O 等 W 锚点契约稳定，最后连 R22 测试一并迁移。F 的 _draw/_dress 与 advance 仍是有序帧表，不把每个阶段独立 _process/queue_redraw，不开多个静态天空缓存、不做全局 Node autoload。
4. **每一切片放行条件。** Python35+原 C#/Python 五套基线 2347（基线未变时，一项不可少），原 PoolCoverage/*.gd 和相关动作/切换探针保持原有测试入口；另测原产线完整注册与实际加载、动态 visible.* 渐隐注销、清场/连续施法/获益合并/多席物料不串色、tiers及 Death 清理、本地/远端受支持的纯视觉分支。A/B 同一 GPU、相位、相机、颜色空间，冻结本地像素原帧比较（逐帧哈希优先；噪声先做同版重复跑定容差，不能事后放宽）。面部/白曝/撤除可辨识度 **对齐本次既有基线而非强制为零**；这单发现的艺术缺陷不应与架构拆分同批偷偷修掉。第一次出现超差保留坏帧/最小动作，退回上一个独立切片，复跑基线；性能与生命周期同样是门禁。
5. **加载/性能影响是待测假设。** tools/pack_pck.gd:_walk_and_add 会递归纳入新的 .gd/.uid，处理 .import 和 .godot/imported，排除不该打包的目录；工程入口按 res:// 路径预载，主 UID 与原 facade 路径不变。拆文件本身不会缩掉原 27 张 PNG，也不必然降低首帧编译或 GPU draw calls；多几个脚本和 UID 有轻微目录/解析开销，延迟 load 可能把成本推到首次触发。首轮保留原预加载/类级静态网格及采样时机，按每条路径唯一引用，严禁在 draw/advance 中每帧 load/分配 helper。在**未来获得授权时**才进行隔离新 PCK 实际装载，枚举路径、UID、资源依赖，验证 .atlas/.spine-json remap 非空、脚本/UIds齐全及无环，下游入口成功创建；仅文件数/PCK头验证不充分。基线/候选同一冷缓存流程与温启动重复测量，分开记录 load、首次实例、首次有可见结果的帧和稳态 P50/P95、draw calls/内存/实例退场后残留。不能声称当前已节省多少 ms、缩减多少 MB 或真机表现无差。可维护收益来自显式领域边界、层/RID 与数据所有权、低层依赖无环；局部 W仍较大，先用内部纯函数和表改善，不重开渲染层级。

### 逐定义溯源（原行号和提议实现归属）
下表含普通、static、inner 三种定义；被迁移的外部方法只在 F 保留真正的委托 wrapper。不按连续行块硬剪。本清单是用途归类，不是已改动的文件。
**F（11个）：** `_init:46`、`observe:345`、`advance:438`、`_start_signals:1612`、`on_benefit:1632`、`set_party_layout:1937`、`_edge_center:1951`、`_draw:2761`、`_dress:3359`、`attach_rig:3440`、`light_costume:4531`

**S（41个）：** `cancel_emphasis:64`、`_bone:69`、`_heat:77`、`_flare:81`、`_weight:85`、`current_lead:341`、`_read_action:411`、`reserve_cast_space:433`、`_notice:594`、`_advance_signals:604`、`_silk_rest:615`、`_wind:629`、`_refresh_costume:650`、`_recount_costume:662`、`_recount_chart:673`、`_show:749`、`_lit:752`、`_follow_shoes:1018`、`_family:1606`、`_tick_notes:1651`、`_accent:1660`、`_corresponds:1929`、`reset_opening:1933`、`_opening_anchor:1957`、`_on_hand38:2019`、`_packed_party:2573`、`_side_span:2576`、`_packed_above:2581`、`_pendant:2584`、`_gear_rest:3213`、`_seat_flask:3275`、`_flask_opacity:3287`、`neutral_card_cast:4555`、`_answer:4573`、`_herald:4578`、`_read_silver:4644`、`_tincture:4652`、`_g24_origin:4690`、`spring_wave:5171`、`allow_ward_echo:5240`、`ward_at_rest:5246`

**P（24个）：** `_prepare_wash:109`、`_flush_wash:126`、`_prepare_disks:144`、`_disk_index:154`、`_disk:177`、`_wash_light:190`、`_Brush.update:214`、`_wash_stroke:252`、`_glow:263`、`_star:270`、`_grid_index:286`、`_stroke:307`、`_stamp:379`、`_ink:552`、`_tex:790`、`_plane:1404`、`_rope:1459`、`_pin:1472`、`_swatch:1666`、`_silver_center:1966`、`_silver_at:1969`、`_cameo:4567`、`_g24_flow:4657`、`_g32_glass:4734`

**W（59个）：** `_update_chart:728`、`_land:762`、`_cowl:782`、`_prepare_weave:807`、`_textile:825`、`_crescent:877`、`_cut_moon:883`、`_plot25:893`、`_moon:934`、`_reflected_light:1030`、`_prepare_tide:1054`、`_tide_surface:1082`、`_sea_fold:1132`、`_shore:1143`、`_paper25:1195`、`_distant_boat:1229`、`_river:1238`、`_sail:1267`、`_hem:1348`、`_fastener:1355`、`_rig:1363`、`_depth:1412`、`_border:1434`、`_pleat:1487`、`_hip_socket:1501`、`scabbard_at:1504`、`_blades:1507`、`_vial:1556`、`_focus:1673`、`_echo_notes:1685`、`_inset:1758`、`_fleeting:1813`、`_embroidery:2521`、`_party_charms:2594`、`_folded_horizon:2657`、`_cut_silk25:2677`、`_mirror_train:2694`、`_prepare_foam:3090`、`_foam_band:3099`、`_shoals_front:3125`、`_edge26:3166`、`_phantom25:3181`、`_wear_knives:3216`、`_charge_glass:3293`、`_hang_flask:3301`、`_prepare_fold:4593`、`_mantle_fold:4604`、`_g24_cord:4696`、`_g31_reflux:4746`、`_phial:4777`、`_g25_mist:4790`、`_prescription:4850`、`_viper_point:4915`、`_viper_glint:4928`、`_snake:4965`、`_guardians:5048`、`_thorn_seam:5080`、`_library:5115`、`_footfalls:5175`

**O（17个）：** `cast_card:1911`、`_draw_silver_cast:1981`、`_fold_plan40:2025`、`_intro38:2069`、`_focus39:2156`、`_peel39:2197`、`_opening:2260`、`_pour:2820`、`_decant:2857`、`_sky_cloud:2899`、`_sky_mesh:2960`、`_sky_grains:2972`、`_sky_peel:3003`、`_sky_reach:3018`、`_passage:3042`、`_picked_stars:3333`、`_charge_pair41:3408`

**G（16个）：** `_restore_pose:3456`、`_turn:3469`、`_stance:3480`、`_forget_gesture:3544`、`_hear:3551`、`_listen:3567`、`_axis:3600`、`_grin:3611`、`_release_axes:3623`、`_calf:4067`、`_shift:4072`、`_close_lid:4095`、`_eyelid:4117`、`_reverse_palm31:4129`、`_gesture:4150`、`_respond:4455`

### 字段全表（原声明行；按建议持有者聚合）
每项括号内为静态词法观测到的函数归属域，不等于全部写入点；跨域读取用明确的有类型接口或只读视图。内类字段范围另计；未观测到使用的旧字段也保留，不在架构迁移中顺带清理。
**F，2项**：`_trim:30`(FOW)、`_edge_mat:1907`(F)

**S，105项**：`_counts:18`(FS)、`_alpha:19`(FS)、`_lead:20`(FGS)、`_age:21`(FGSW)、`_clock:22`(FGPSW)、`_high:23`(FOPW)、`_hand:25`(FO)、`_other:26`(FO)、`_wrist_pull:27`(无直接使用)、`_belt:31`(FSW)、`_glass_socket:32`(SW)、`_vial_scale:33`(GW)、`_flask_clasp:34`(SW)、`_flask_lean:35`(SW)、`_boot:36`(FOSW)、`_instep:37`(FOSW)、`_elbow:38`(F)、`_shoulder:39`(FW)、`_posed:40`(FO)、`_density:41`(FS)、`_crowd:44`(SW)、`_major:395`(FOSW)、`_cue_only:396`(FO)、`_decanting:397`(F)、`_star_capacity:398`(FO)、`_edge_axes:399`(FO)、`_flask_lip:400`(FO)、`_flask_tip:401`(FO)、`_chapter:402`(FGOS)、`_time:403`(FGOSW)、`_near:404`(FO)、`_far:405`(FO)、`_turn_fade:406`(FSW)、`_spot:407`(FOSW)、`_card1:408`(FO)、`_card2:409`(FO)、`_clearance:429`(FW)、`_remaining:430`(FS)、`_ripple:568`(F)、`_length:569`(W)、`_highpoint:570`(W)、`_root:571`(OSW)、`_chart:572`(FOW)、`_billow:573`(FW)、`_dusk:574`(W)、`_fade:575`(OSW)、`_boat:576`(FW)、`_lake:577`(FSW)、`_stray:578`(SW)、`_signals:584`(FSW)、`_cloth:585`(SW)、`_momentum:586`(S)、`_bias:587`(SW)、`_ship_fill:588`(SW)、`_box_fill:589`(S)、`_glass_fill:590`(SW)、`_goal_rest:641`(SW)、`_sky_rest:642`(SW)、`_wave_rest:643`(SW)、`_sail_rest:644`(SW)、`_lit_rest:645`(S)、`_chart_dirty:646`(SW)、`_close_silk:647`(FSW)、`_dawn:648`(SW)、`_heel_air:1014`(S)、`_landing:1015`(SW)、`_support:1016`(SW)、`_pins:1331`(SW)、`_speeds:1332`(SW)、`_angles:1333`(SW)、`_omega:1334`(SW)、`_parallax:1335`(SW)、`_silk_end:1336`(W)、`_silk_tip:1337`(W)、`_silk_sag:1338`(W)、`_loop0:1339`(W)、`_loop1:1340`(W)、`_ribbon:1341`(OSW)、`_both:1342`(SW)、`_case_fold:1343`(SW)、`_band_size:1344`(W)、`_basil:1345`(SW)、`_air:1346`(W)、`_notes:1602`(FOSW)、`_last_note:1603`(FW)、`_cast:1899`(FOSW)、`_cast_age:1900`(FOSW)、`_cast_len:1901`(FO)、`_reprise:1903`(OW)、`_rear:1904`(FOS)、`_ahead:1905`(FOS)、`_room:1906`(FOW)、`_chest:3436`(FW)、`_eyes:3437`(FOSW)、`_trace_gesture:3542`(GO)、`_pinbone:4561`(FW)、`_flashes:4562`(FSW)、`_drips28:4563`(FW)、`_tap28:4564`(F)、`_steel:4565`(OSW)、`_holds_edge:4566`(GOSW)、`_fang:4898`(FGW)、`_folios:5111`(SW)、`_stride:5112`(SW)、`_echo_lock:5113`(FS)

**P，25项**：`_light:24`(FPW)、`_wash:98`(P)、`_painting:99`(FP)、`_wet_points:100`(PW)、`_wet_colors:101`(PW)、`_wet_uv:102`(PW)、`_wet_tri:103`(PW)、`_solid_uv:104`(PW)、`_brush_cursor:105`(FP)、`_ring:138`(P)、`_light_core:139`(P)、`_light_edge:140`(P)、`_light_uv:141`(P)、`_disk_indices:142`(P)、`_Brush._ctrl:204`(P 内类)、`_Brush._end:205`(P 内类)、`_Brush._width:206`(P 内类)、`_Brush._steps:207`(P 内类)、`_Brush._a:208`(P 内类)、`_Brush._b:209`(P 内类)、`_Brush._strength:210`(P 内类)、`_Brush.points:211`(P 内类)、`_Brush.colors:212`(P 内类)、`_brushes:251`(P)、`_indices:285`(FP)

**W，41项**：`_cloth_uv:800`(W)、`_heights:801`(W)、`_lifts:802`(W)、`_shades:803`(W)、`_lips:804`(W)、`_shine:805`(W)、`_moon_points:881`(W)、`_moon_faces:882`(W)、`_lip_uv:1041`(W)、`_sea_warp_axis:1042`(W)、`_sea_alpha:1043`(W)、`_sea_v:1044`(W)、`_sea_t:1045`(W)、`_sea_sin:1046`(W)、`_sea_soft:1047`(W)、`_sea_band:1048`(W)、`_sea_swell:1049`(W)、`_sea_edge:1050`(W)、`_sea_bulge:1051`(W)、`_sea_silk:1052`(W)、`_voyage_uv25:1193`(W)、`_voyage_ix25:1194`(W)、`_pleats25:2673`(W)、`_ripples25:2674`(W)、`_seam_uv25:2675`(W)、`_foam_x:3084`(W)、`_foam_y:3085`(W)、`_foam_hue:3086`(W)、`_foam_drift:3087`(W)、`_foam_path:3088`(W)、`_moon_verts26:3163`(W)、`_moon_uv26:3164`(W)、`_moon_cols26:3165`(W)、`_flask_fold_uv:3299`(W)、`_fold_u:4583`(W)、`_fold_arc:4584`(W)、`_fold_drop:4585`(W)、`_fold_width:4586`(W)、`_fold_front:4587`(W)、`_fold_back:4588`(W)、`_row_rip:5110`(W)

**O，5项**：`_cast_serial:1902`(O)、`_has_ink_fan:1909`(O)、`_sky_depth:2999`(O)、`_sky_vapour:3000`(O)、`_sky_dust:3001`(O)

**G，10项**：`_rest:3435`(G)、`_pending:3531`(FG)、`_acting:3532`(FG)、`_acted:3533`(G)、`_wait_age:3534`(G)、`_gesture_age:3535`(G)、`_hunt28:3538`(FG)、`_signals_now:3539`(FG)、`_ensemble:3540`(FG)、`_turns:3541`(G)

### 资源预载清单（29/29）
同一 res://gemini_silent/ URI 只指向同一生产资源；以下仅列声明/使用行，引用不等于单次运行必画。未来集中引用不会自动减小资源包。

|原行|符号|资源（相对 res://gemini_silent/）|
|---:|---|---|
|375|`MANTLE`|`vfx_hd/vfx_hd_11_refractive_prism_cloak.png`|
|376|`FOG`|`vfx_hd/vfx_hd_10_toxic_fog_plume.png`|
|377|`GAZE`|`vfx_hd/vfx_hd_15c_sneaky_eyes.png`|
|378|`DROPLET`|`vfx_hd/vfx_hd_13b_accelerant_drop.png`|
|390|`FOLIO`|`vfx_hd/hakimi_star_folio.png`|
|562|`NIGHT`|`vfx_hd/hakimi_mantle.png`|
|563|`HARBOR`|`vfx_hd/hakimi_harbor.png`|
|580|`VOYAGE`|`vfx_hd/hakimi_voyage.png`|
|1327|`RIDGE`|`vfx_hd/hakimi_viaduct.png`|
|1486|`WEFT`|`vfx_hd/hakimi_weft.png`|
|1887|`LEAF`|`vfx_hd/vfx2_star_card_blue_gold.png`|
|1888|`WARD`|`vfx_hd/vfx_hd_03_star_prism_shield.png`|
|1889|`PETAL`|`vfx_hd/vfx_hd_08b_rose_petal.png`|
|1890|`SHARD`|`vfx_hd/vfx_hd_08c_crystal_shard.png`|
|1891|`SERP_M`|`vfx_hd/vfx_hd_09c_serpent_layer_center_mid.png`|
|1892|`SERP_L`|`vfx_hd/vfx_hd_09c_serpent_layer_left_near.png`|
|1893|`SERP_R`|`vfx_hd/vfx_hd_09c_serpent_layer_right_far.png`|
|1894|`SAND`|`vfx_hd/vfx_hd_13_accelerant_hourglass.png`|
|1895|`BRIAR`|`vfx_hd/vfx_hd_14b_abrasive_vine_ribbon.png`|
|1896|`THORN`|`vfx_hd/vfx_hd_14c_crystal_thorn_a.png`|
|1897|`WIND`|`vfx_hd/vfx_hd_16b_footwork_wind_ribbon.png`|
|1898|`GLINT`|`vfx_hd/vfx_hd_17b_accuracy_glint.png`|
|1946|`_edge_mat.shader`|`shaders/hakimi_party_edge.gdshader`|
|1964|`SILVER_PROP`|`vfx_hd/hakimi_moonsteel.png`|
|2017|`FirstSteel38`|`scripts/hakimi_relics.gd`|
|4558|`EQUINOX`|`vfx_hd/hakimi_equinox.png`|
|4559|`SURGE`|`vfx_hd/vfx_hd_04_poison_nebula_wave.png`|
|5108|`VEIL_RIBBON`|`vfx_hd/vfx_hd_15b_dodge_guard_ribbon.png`|
|5109|`ECHO_KNIFE`|`vfx_hd/vfx_hd_12b_blade_echo.png`|

复核入口：按行锚点 `^(static )?func `、`^func `、`^static var `、`^var `、内类缩进 method 另计；`git grep -n -I 'hakimi_constellation' -- tests` 与 `git grep -n -I -E 'HakimiConstellation|_constellation|reserve_cast_space|scabbard_at'` 交叉覆盖直接路径/动态依赖，外加对 tests 目录工作树非生成脚本的全文检索。三个类级网格、内类方法不能混入 164 的声明口径。


## 4. 验收交接与下一门
- 已完成视觉组35单开+6组合（全部32项撤除）及3张真实GPU拼板、源码逐定义/共享状态/预载与6模块蓝图，Python原35项测试通过。未做实现、未作完整构建或五套回归宣称。
- 尚被中止的两项产出：本地 sts2.dll 的能力真值/缺口；vfx_hd 和 shaders 的可安全清理死资源完整列表。等用户重新授权后补齐，勿提前将本单标成 COMPLETE 或进入 WO-003B 实施。
- Gemini 现在可审三图和上述量化观察，最终意象取舍待用户确认。未批准具体图形路线、未删除资源、未开始拆分。
- 本次汇总前再次检查报告、附录与三张成品哈希，复核 HEAD/受追踪工作树；保持所有生产脚本不变。
