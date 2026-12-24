# WO-003B-S2 独立终验回执

**PASS：工单的全部硬性量化及工程门槛通过，交 Gemini 视听终审。** C06 涂毒虽真实可辨、无新增遮面，但密集组合全局模板识别仍有余量，详见第 5 节；未虚称全部32项排名第一，不额外创造数值门槛。总控确认按原工单验收。
工作树 wip/b06-next；基线 bfd8d5a64b10979bee45a3fb814e5a9970efecbf；本地完成 2026-12-24T15:48:22+08:00。所有实现代理正式停写后冻结独立候选。真实隔离 Windows Godot/Spine GPU，非原游戏主进程或真实联机性能。未提交、推送、PCK、部署、发布、Steam mods 写入、启动原版游戏。

## 1. 执行代理及责任

| 子代理 | 实际模型 / 推理档 | 独占写范围 | 交接自测（不代替独立验收） |
|---|---|---|---|
| wo003bs2_fs | gpt-6.2-astra / ultra | F/S门面与状态，去共享布水、活刃采样及空间门控 | 2730/2730、Spine动态16052/16052 |
| wo003bs1_module | gpt-6.2-astra / ultra | W视觉编排 | 61组辅助GPU场景、10精品A/B相同 |
| wo003bs1_alias | gpt-6.2-astra / ultra | rim shader三相位与纯时钟 | GPU隔离材质60/60 |
| wo003bs1_dead | gpt-6.2-astra / ultra | 三份官方Godot无损import，不改源图 | 三源SHA、9区域、独立冷导入通过 |
| wo003bs1_tests | gpt-6.2-astra / ultra | 原39契约+3新正向测试 | 42/42，原AST未变 |
| wo003bs1_verify | gpt-6.2-astra / ultra | 独立审计/实录/量化、五媒体与回执 | 478+478帧主矩阵、另74帧组件及动作、60精品零差、2354/2354等下文 |

以上模型档位是总控派遣记录。验收未改业务。三张PNG为总控预先签收落盘，本单只导入不改原像素。

## 2. 五件成品

| 路径 | 实测规格 | bytes | SHA-256 |
|---|---|---:|---|
| work/dispatch/captures/wo003b_s2_silent_powers_p1.png | 1920×3120 | 1,020,636 | AB6E8FC6E170695729D0FFFDC44EB0211063F3AA489D77BEA469B74DAFDF1C48 |
| work/dispatch/captures/wo003b_s2_silent_powers_p2.png | 1920×3120 | 1,336,259 | 8ED0D4B358430DAC2CABD7B42517D59FD2BB4E6B0063863BC0EF95891036EE16 |
| work/dispatch/captures/wo003b_s2_multibuff_combos.png | 1920×2208 | 993,638 | 605F2DD1863B0E14BC1CDCFCCEA74E7F06555892AE751F670C71F16B00545677 |
| work/dispatch/captures/wo003b_s2_before_after_rework.png | 2160×2480 | 990,966 | 5C30CD1F05F0270FAFC8B8E29AF56FD3ABA3A628DE68EB895AA923C5A25FBE84 |
| work/dispatch/captures/wo003b_s2_showcase_60fps.mp4 | 1280×720/60fps/3030帧/50.500s/H.264/无音轨 | 25,979,964 | 59AC981552D506CFC390A285CFB277A5593BE38E08A62AD853B83ECBA3D13DAA |

P1 S01–18；P2 S19–35+idle；多态拼板6组32撤除；before/after 24组合计16项重作状态、4提示、C02/C04/C05/C06；五件实际写入、读回核对SHA。所有PNG是原生GPU画面仅排版，无合成美术效果。视频19段：16单态各150帧、3组合各210帧；原生逐步渲染共3030帧；FFprobe完整解码计数3030、avg_frame_rate=60/1、50.500s、仅一个H.264视频流，无音轨。19段解码代表帧实际检查，相邻实拍原帧最少变化61,193 px；解码对原帧RGB平均绝对差最大1.8181，因正常H.264有损压缩。已目检四整张拼板与动态视频代表解码帧，中文英文角标清晰，无禁字符和隐藏内容。渲染及PNG写盘耗时138.05s，60fps指固定1/60引擎步与输出帧率，**不宣称真实安装游戏性能**。

## 3. 独立冷缓存与量化方法

真实RTX 4070 Ti，OpenGL API 3.3.0 NVIDIA 610.88、Godot 4.5.1 stable mono f62fdbde1、Spine资源4.2.43及真实GDExtension。A来自固定commit archive，B来自停写工作树冻结，独立全新缓存；同一原生机位640×400、GL Compatibility色空间、暗星夜#17152a、.29倍率、320/328锚点、确定性seed309403、idle_loop、关闭眼追踪及随机环境粒子用于clean量化。实际director.setup_director/step_director/sync_active_powers、原骨架与shader；不模拟效果。35单态+idle及6叠压t1.6=96步，同组保持至3.2对照与1.6撤去后演进至3.2；35单模板3.2。A/B各478真实图，各478实际创建释放；另A30旧佩戴动作、B44（组件14+佩戴30）及3030录像帧。A的C02撤预判实测26px，确复现003A；本表其他值为本次固定A/B实测，不拿历史数冒充本次。

Δ12/32：相对同相位idle的max绝对RGB差≥12/32像素，含合法姿态/主体相位变化；P12/32：同姿态同主体shader，关闭独立后层及前饰的直接绘层最大RGB差。脸槽实际在骨骼最后更新时设alpha0建立本姿态可见面部mask，与同姿态body相比max差≥4为ROI；不是固定矩形，不把合法姿态和主体shader算成遮脸。脸遮挡计ROI内P≥12，同时严格核峰0/0/0。当前ROI 605–622px；两个重复控制idle/accuracy的full/body/face前后各自完全一致。近白定义R/G/B均≥245，全B41主场最高13/256000=0.005078%，相对idle新近白最大连通块4px（A也4）；是稀疏笔触/原亮点，不见过曝斑。精准既有6个直接近白减至1个旧坐标原值，新增0。撤除辨识为相同相位全图/绘层带符号8×8 RGB block向量各0.5权重，与3.2单态模板余弦；只表示这一测量化排名，不是肉眼识别率。

## 4. 全35单态、idle、6组、32撤除 Before→After

### 4.1 35单开

| 编号/ID | Δ12 | Δ32 | P12 | P32 | B脸ROI n /侵入率/RGB峰 | 近白px |
|---|---:|---:|---:|---:|---|---:|
| S01 abrasive | 30,819→3,201 | 25,913→2,678 | 30,676→3,201 | 25,907→2,678 | 617 / 0.00% / 0/0/0 | 4→3 |
| S02 accelerant | 13,218→15,361 | 8,944→11,041 | 1,288→3,643 | 1,085→3,302 | 613 / 0.00% / 0/0/0 | 1→1 |
| S03 accuracy | 10,242→10,408 | 6,369→6,476 | 1,020→1,099 | 827→850 | 605 / 0.00% / 0/0/0 | 6→1 |
| S04 afterimage | 9,155→9,155 | 8,752→8,752 | 9,156→9,156 | 8,752→8,752 | 617 / 0.00% / 0/0/0 | 4→4 |
| S05 anticipate | 822→1,957 | 484→1,908 | 822→1,957 | 484→1,908 | 617 / 0.00% / 0/0/0 | 3→3 |
| S06 blur | 20,348→20,348 | 13,535→13,535 | 7,906→7,906 | 5,511→5,511 | 609 / 0.00% / 0/0/0 | 0→0 |
| S07 bullet_time | 1,605→1,605 | 1,493→1,493 | 1,605→1,605 | 1,493→1,493 | 617 / 0.00% / 0/0/0 | 6→6 |
| S08 burst | 12,214→14,946 | 8,136→10,735 | 911→4,882 | 392→3,680 | 616 / 0.00% / 0/0/0 | 10→10 |
| S09 corrosive_wave | 1,275→1,779 | 1,185→1,638 | 1,182→1,686 | 1,100→1,553 | 617 / 0.00% / 0/0/0 | 3→3 |
| S10 dodge_and_roll | 7,163→7,163 | 5,072→5,072 | 7,024→7,024 | 5,038→5,038 | 617 / 0.00% / 0/0/0 | 3→3 |
| S11 double_damage | 6,858→1,137 | 4,711→976 | 6,719→1,137 | 4,677→976 | 617 / 0.00% / 0/0/0 | 3→3 |
| S12 draw_cards_next_turn | 978→2,324 | 131→373 | 978→2,324 | 131→373 | 617 / 0.00% / 0/0/0 | 3→3 |
| S13 energy_next_turn | 1,365→2,281 | 831→1,303 | 1,365→2,281 | 831→1,303 | 617 / 0.00% / 0/0/0 | 3→3 |
| S14 envenom | 12,700→12,767 | 8,570→8,590 | 1,241→1,231 | 907→900 | 613 / 0.00% / 0/0/0 | 1→1 |
| S15 fan_of_knives | 11,766→13,223 | 7,846→9,125 | 837→2,294 | 677→1,956 | 615 / 0.00% / 0/0/0 | 1→1 |
| S16 footwork | 5,159→5,159 | 4,614→4,614 | 5,159→5,159 | 4,614→4,614 | 617 / 0.00% / 0/0/0 | 9→9 |
| S17 free_skill | 897→2,072 | 411→933 | 897→2,072 | 411→933 | 617 / 0.00% / 0/0/0 | 3→3 |
| S18 infinite_blades | 11,930→14,108 | 8,028→9,824 | 1,001→3,179 | 859→2,655 | 615 / 0.00% / 0/0/0 | 0→1 |
| S19 intangible | 8,081→18,948 | 5,600→15,826 | 7,942→4,690 | 5,566→2,801 | 617 / 0.00% / 0/0/0 | 3→3 |
| S20 master_planner | 28,136→14,816 | 23,263→10,836 | 18,041→3,612 | 16,517→3,354 | 618 / 0.00% / 0/0/0 | 1→0 |
| S21 nightmare | 2,663→2,663 | 1,412→1,412 | 2,663→2,663 | 1,412→1,412 | 617 / 0.00% / 0/0/0 | 3→3 |
| S22 no_draw | 218→2,261 | 79→1,174 | 218→2,261 | 79→1,174 | 617 / 0.00% / 0/0/0 | 3→3 |
| S23 noxious_fumes | 21,814→21,814 | 16,262→16,262 | 9,884→9,884 | 8,403→8,403 | 613 / 0.00% / 0/0/0 | 1→1 |
| S24 phantom_blades | 13,019→13,019 | 8,889→8,889 | 2,099→2,099 | 1,723→1,723 | 615 / 0.00% / 0/0/0 | 1→1 |
| S25 retain_hand | 7,897→7,897 | 5,022→5,022 | 7,758→7,758 | 4,988→4,988 | 617 / 0.00% / 0/0/0 | 3→3 |
| S26 serpent_form | 38,914→38,914 | 32,960→32,960 | 38,772→38,772 | 32,953→32,953 | 617 / 0.00% / 0/0/0 | 4→4 |
| S27 shadow_step | 17,995→17,995 | 11,629→11,629 | 6,706→6,706 | 4,694→4,694 | 613 / 0.00% / 0/0/0 | 0→0 |
| S28 shadowmeld | 8,823→16,914 | 6,389→13,514 | 8,685→978 | 6,355→0 | 617 / 0.00% / 0/0/0 | 3→3 |
| S29 sneaky | 41,000→19,522 | 32,316→13,617 | 30,853→8,689 | 26,062→6,943 | 613 / 0.00% / 0/0/0 | 1→0 |
| S30 speedster | 42,146→16,215 | 33,304→11,315 | 30,879→4,185 | 26,072→3,616 | 609 / 0.00% / 0/0/0 | 1→0 |
| S31 the_hunt | 14,691→14,691 | 13,380→13,380 | 14,691→14,691 | 13,380→13,380 | 617 / 0.00% / 0/0/0 | 4→4 |
| S32 tools_of_the_trade | 20,803→20,803 | 19,561→19,561 | 20,803→20,803 | 19,561→19,561 | 617 / 0.00% / 0/0/0 | 4→4 |
| S33 tracking | 26,553→26,553 | 21,961→21,961 | 18,050→18,050 | 16,731→16,731 | 605 / 0.00% / 0/0/0 | 1→1 |
| S34 well_laid_plans | 29,764→29,764 | 24,914→24,914 | 19,669→19,669 | 18,168→18,168 | 618 / 0.00% / 0/0/0 | 1→1 |
| S35 wraith_form | 41,086→27,111 | 32,414→22,640 | 30,963→6,847 | 26,157→6,066 | 614 / 0.00% / 0/0/0 | 1→0 |
| IDLE_BASELINE | 0→0 | 0→0 | 0→0 | 0→0 | 617 / 0.00% / 0/0/0 | 3→3 |

35/35真实非零差，全35+待机直接脸部峰0/0/0，0.00%。

### 4.2 同时叠压

|组|Δ12|Δ32|P12|P32|B脸ROI n /侵入率/RGB峰|近白px|组内Top1|
|---|---:|---:|---:|---:|---|---:|---:|
| C01 / 3态 | 17,450→17,658 | 12,946→13,081 | 7,261→7,377 | 6,497→6,548 | 610 / 0.00% / 0/0/0 | 10→7 | 3→3/3 |
| C02 / 3态 | 12,678→14,635 | 12,032→13,940 | 12,677→14,634 | 12,032→13,940 | 617 / 0.00% / 0/0/0 | 6→6 | 2→3/3 |
| C03 / 4态 | 22,409→23,872 | 16,705→18,266 | 10,987→12,580 | 9,147→10,791 | 614 / 0.00% / 0/0/0 | 1→1 | 4→4/4 |
| C04 / 5态 | 53,032→55,874 | 44,587→47,386 | 41,949→44,779 | 37,471→40,265 | 609 / 0.00% / 0/0/0 | 4→5 | 4→5/5 |
| C05 / 5态 | 55,882→65,011 | 46,499→55,130 | 45,141→49,124 | 39,144→40,919 | 622 / 0.00% / 0/0/0 | 11→13 | 2→4/5 |
| C06 / 12态 | 64,611→78,840 | 54,965→67,676 | 56,337→64,863 | 49,860→55,339 | 611 / 0.00% / 0/0/0 | 2→2 | 6→9/12 |

全6叠压直接脸部峰0/0/0，0.00%。

### 4.3 32次实际相位撤除

|组/撤除能力|Δ12|Δ32|P12|P32|组内排名|全35排名|目标余弦|
|---|---:|---:|---:|---:|---:|---:|---:|
| C01 / accuracy | 8,720→8,927 | 5,406→5,533 | 461→580 | 399→445 | 1→1 | 2→1 | 0.02837→0.08436 |
| C01 / phantom_blades | 10,905→11,455 | 7,469→7,867 | 2,175→2,560 | 1,822→2,063 | 1→1 | 1→1 | 0.60577→0.63199 |
| C01 / footwork | 8,125→8,135 | 7,258→7,266 | 8,125→8,135 | 7,259→7,267 | 1→1 | 1→1 | 0.94808→0.94824 |
| C02 / afterimage | 13,780→13,780 | 12,147→12,147 | 13,780→13,780 | 12,147→12,147 | 1→1 | 11→6 | 0.33446→0.33446 |
| C02 / footwork | 14,224→14,321 | 11,073→11,222 | 14,224→14,321 | 11,074→11,223 | 1→1 | 11→6 | 0.17325→0.19046 |
| C02 / anticipate | 26→1,974 | 2→1,902 | 26→1,974 | 2→1,902 | 3→1 | 18→1 | 0.00000→1.00000 |
| C03 / noxious_fumes | 11,688→10,096 | 8,321→6,959 | 8,962→7,488 | 7,227→5,906 | 1→1 | 1→1 | 0.74600→0.67120 |
| C03 / envenom | 3,393→3,333 | 1,494→1,478 | 678→715 | 376→381 | 1→1 | 1→1 | 0.16246→0.14225 |
| C03 / accelerant | 4,179→6,412 | 2,289→4,350 | 1,453→3,777 | 1,195→3,285 | 1→1 | 1→1 | 0.47776→0.68389 |
| C03 / corrosive_wave | 3,326→3,858 | 1,416→2,057 | 600→1,250 | 322→1,004 | 1→1 | 1→1 | 0.39353→0.74195 |
| C04 / well_laid_plans | 15,054→43,578 | 6,796→30,093 | 12,123→40,645 | 5,694→28,961 | 1→1 | 1→2 | 0.25395→0.04388 |
| C04 / tools_of_the_trade | 20,444→37,235 | 11,503→24,534 | 17,512→34,300 | 10,402→23,401 | 1→1 | 1→1 | 0.36190→0.24213 |
| C04 / master_planner | 12,450→18,579 | 5,202→9,271 | 9,519→15,657 | 4,100→8,165 | 3→1 | 25→3 | -0.10442→0.03519 |
| C04 / blur | 14,599→20,280 | 8,343→10,575 | 4,443→10,109 | 2,141→4,356 | 1→1 | 1→1 | 0.54653→0.53188 |
| C04 / dodge_and_roll | 5,571→11,263 | 2,102→4,326 | 2,649→8,341 | 1,000→3,221 | 1→1 | 1→1 | 0.53026→0.50280 |
| C05 / wraith_form | 38,733→29,919 | 22,722→20,964 | 30,552→16,714 | 17,796→10,276 | 3→1 | 20→1 | -0.03573→0.92715 |
| C05 / serpent_form | 40,334→39,477 | 27,534→31,112 | 39,290→37,968 | 27,086→30,672 | 1→1 | 1→1 | 0.45410→0.92910 |
| C05 / nightmare | 6,647→6,799 | 4,177→3,967 | 5,629→5,936 | 3,738→3,605 | 3→3 | 27→29 | -0.14907→-0.10327 |
| C05 / bullet_time | 3,974→4,215 | 2,005→1,932 | 2,956→3,348 | 1,566→1,569 | 3→1 | 16→10 | 0.07140→0.22158 |
| C05 / burst | 11,628→15,174 | 7,012→9,699 | 3,277→7,558 | 1,175→4,604 | 1→1 | 1→1 | 0.67388→0.85685 |
| C06 / serpent_form | 30,994→41,919 | 18,600→26,927 | 30,993→41,899 | 18,600→26,924 | 1→1 | 1→1 | 0.33640→0.40520 |
| C06 / wraith_form | 30,672→33,390 | 13,153→20,448 | 23,014→22,302 | 8,790→11,613 | 2→1 | 4→1 | 0.10973→0.93473 |
| C06 / accuracy | 24,657→22,624 | 9,262→7,734 | 19,657→18,140 | 6,782→5,623 | 1→1 | 1→1 | 0.18597→0.25796 |
| C06 / fan_of_knives | 18,824→17,528 | 6,301→5,943 | 18,824→17,527 | 6,301→5,943 | 5→1 | 14→1 | 0.01619→0.72160 |
| C06 / infinite_blades | 19,519→18,278 | 6,765→6,438 | 19,519→18,277 | 6,764→6,438 | 1→1 | 1→1 | 0.17564→0.76248 |
| C06 / envenom | 19,425→16,896 | 6,574→4,972 | 19,425→16,895 | 6,574→4,972 | 5→5 | 15→18 | 0.00919→-0.00356 |
| C06 / noxious_fumes | 27,721→23,796 | 13,263→10,334 | 27,720→23,789 | 13,262→10,334 | 1→1 | 1→1 | 0.68255→0.64385 |
| C06 / accelerant | 19,993→18,626 | 7,295→7,164 | 19,993→18,626 | 7,295→7,164 | 1→1 | 1→1 | 0.32569→0.59070 |
| C06 / footwork | 20,747→18,404 | 7,357→5,438 | 20,747→18,404 | 7,357→5,438 | 4→3 | 14→14 | 0.03471→0.00319 |
| C06 / abrasive | 19,408→10,927 | 6,707→3,746 | 19,408→10,927 | 6,707→3,746 | 1→1 | 1→1 | 0.09838→0.37277 |
| C06 / well_laid_plans | 34,310→39,022 | 19,136→21,289 | 27,336→32,555 | 14,819→17,600 | 2→1 | 7→1 | 0.00979→0.01570 |
| C06 / afterimage | 22,433→22,653 | 7,925→7,188 | 22,432→22,655 | 7,925→7,188 | 11→11 | 34→31 | -0.01753→-0.01685 |

32/32实际撤去目标、活动快照与预期精确相同、同相位非零差。组内Top1 21/32→28/32；全35 Top1 18/32→23/32。C02预判26→1974px（75.9×）、排名3→1、cos0→1.0；C04规划绘层9519→15657、排名3→1；C05幽魂组内3→1/全35第20→1，cos−0.03573→0.92715，去共享大布使撤除更精确，不因总面积减小算退化。

## 5. 逐项视觉与硬门槛结论

**A/C 共享载体隔离。** A1–A5五独立单态实际 sky_rest/wave_rest/chart/lake 均0、density均1，无旧共用紫布/紫水；C1三态wave_rest/lake/chart均0（sky_rest仍保留brief小量0.062，不绘大风景）。原设计相互区别：A3猫眼暗帷幕和尾巴不同夜魇；A4三不同相位速度丝带和星尘不同极光单披帛；A5金怀表在C04实际与古籍错位，互不覆盖。

- **A1 月轮**：真实生产 _wraith_dial 在live frame下隔离实绘7相位（.4/.8/1.2/1.6/2.0/2.6/3.2s），alpha>=20外框恒[228,288,412,351]即184×63px，名义宽212、投影0.34、理论水平。实际投影矩阵Gram=diag(1,0.1156)（浮点误差级），center=(0,-10)，世界Y恒319.299987792969，纵向漂移0。实际画笔光栅主轴最大偏角0.01283°，是亚像素笔触而非整体倾斜。七帧确实缓转、哈希不同；冷烟后层不透明度0.32/前0.23，6枚错相升粒。主体画面脚轮水平稳定。
- **A2 荆棘**：真实前景与后景完整合成各独立绘层P12 2041/1182；同时去主体隔离原生产枝条函数，alpha加权亮度前68.08、后111.29，前暗后亮。源后枝内在斜向+压高度+附加−7°，前枝约−20°，两段非对称环绕；实际on_benefit后同相位前/后组件哈希均改变，反击脉冲成立，无面部覆盖。
- **B1/B2**：burst P12 911→4882，双环与弧可读；fan837→2294，实际3枚错位冰刃，C06组内5→1；infinite1001→3179独立虚空裂隙；accuracy1020→1099，右侧金十字零新增近白，三者形态分离。
- **B3**：accelerant1288→3643，C03撤去1453→3777，放大腰毒瓶与气泡分离毒液；corrosive_wave1182→1686，C03撤去600→1250，真实酸波组件仅后绘层，独立有效高度22.989名义单位<26。腿ROI 2592，6半透明靴边背景像素变化达到Δ12（RGB峰19/53/48），实际y306–316、绝无前酸波罩腿；图中贴地酸波与上升毒雾清楚区分。不能将靴半透明边背景透色伪称所有像素无差。
- **B4**：anticipate822→1957，冰青晶盾、前足印与足迹分离，C02撤除1974、排名1。
- **C1**：真实GPU透明控制体与脸/腿槽遮罩：Wraith、Intangible、Shadowmeld脸部Alpha P10/25/50/75/90均1.0（>=.90）。幽魂腿部P10/P25 .741/.745，冰白无实体 .643/.647；真实复合服饰的多层覆盖可提高合成Alpha，不把合成像素当单层shader值。影态浓靛紫但粉金双眼/五官仍清晰；双倍伤害独立绯金刃弧。Tier0全部16态active vs idle 原帧RGBA逐像素0差、三相位uniform都0。
- **四提示**：no_draw从218→2261 P12，处1200–2400目标内；draw_cards_next_turn978→2324，free_skill897→2072，energy_next_turn1365→2281。实际图示仍小巧；面积比例不等价主观可读性线性比例。
- **B3动作真刃**：envenom/double_damage真实Spine两动作各4相位，共16个full/body/face场景活附件/四端点记录，全部脸RGB峰0。追加真实佩戴动作0.10/0.30/0.70/1.30/1.60s，两状态10样本：0.3/0.7s两附件都卸下，两状态直接绘层精确相同（新刃效果差0），取回后再分化（P12差1071–1910）；0.3s四坐标(367,141/142),(368,143),(369,147)的1级抗锯齿峰[1,1,0]在固定旧A与新B逐坐标完全同值，Δ12计数0，既有路径非S2新侵入。正式41主+20紧队形+16攻击姿势峰严格0，不冒称额外所有帧绝对0。
- **C06涂毒辨识余量（终审关注，非硬门失败）**：单态P12 1241→1231，C03撤除678→715，组内保持第1；C06绘层撤19425→16895、组内仍第5，cos .00919→−.00356。GPU实际双匕骨段9px邻域：C03持有绿217→270px、撤去后205绿像素消失；C06持有绿196→183、撤去后183绿像素全部消失。真实绿双刃与凝滴可读，撤去即消失而金十字、冰刀扇、毒瓶/毒雾仍在；与其他状态不撞脸，真实动作跟随/门控通过。工单§3.2硬性条款是清晰可读、互不撞脸；§2 B3大幅提升为定性目标，未指定C06排名或像素阈值。本次总控确认不扩充硬阈值、不返工，保留真实全局模板不足供Gemini终审，不虚报所有指标均提升。

### 十精品零回归

0.4/0.8/1.6/2.4/3.2/4.0秒六相位，各真实640×400 RGBA逐像素比较，共60对、15,360,000像素、0像素变化、最大通道差0。组合因新状态/预算重排而有视觉差异，不把保持单态精品误解为所有旧组合全图必须相同。

|保留精品|A/B对数|最大通道差|变化像素|结果|
|---|---:|---:|---:|---|
| serpent_form | 6 | 0 | 0 | PASS |
| noxious_fumes | 6 | 0 | 0 | PASS |
| tools_of_the_trade | 6 | 0 | 0 | PASS |
| well_laid_plans | 6 | 0 | 0 | PASS |
| nightmare | 6 | 0 | 0 | PASS |
| bullet_time | 6 | 0 | 0 | PASS |
| afterimage | 6 | 0 | 0 | PASS |
| footwork | 6 | 0 | 0 | PASS |
| phantom_blades | 6 | 0 | 0 | PASS |
| tracking | 6 | 0 | 0 | PASS |

### 紧队形及生命周期

实际20紧队形场景=16修改单开+C02/C04/C05/C06，生产set_party_layout(120,210)，在实际材质边界计算像素中心（保留1px光栅边缘），每组边界外直接绘层Δ12=0、峰0，脸峰0/0/0。保留既有大景在固定640视窗可触左缘（旧也是），1280×720录像代表C06主体清楚；模拟座位边界，不冒称原游戏四人实际联机。A/B各478轮真实rig创建释放；先释放director、仍保持Spine信号源存活，核4类连接 before_animation_state_apply/before_world_transforms_change/animation_started/animation_event 均清；弱引用失效、viewport无残留子节点。明确10轮压力节点A 2→2、B 2→2，孤儿均0→0，Spine信号0残留；附加组件/动作和视频场景同样通过释放断言。未新增每帧0速度Spine残影。

## 6. DAG、测试契约与签收素材

|代号|文件|行数|实际依赖|UID|候选SHA256|
|---|---|---:|---|---|---|
| F | hakimi_constellation.gd | 508 | G, O, P, S, W | uid://bydel40rtbtvg | 6600F385856136E8323F9B7DEF17825BFDE42C3C7B838FE766C06682EFA0D42D |
| S | hakimi_constellation_state.gd | 532 | 无 | uid://b6fj80rqgt1hx | 507315A4823D3106BC855BFB269D2893051F7991591558F041C3CBAD6409A3AA |
| P | hakimi_constellation_paint.gd | 457 | S | uid://bpe7rcf4h437l | 7D0DA7B9C81961E6D06D7880C323BA32D5FC69DB06E28B5DE6341243D6C8ABA2 |
| W | hakimi_constellation_wardrobe.gd | 2425 | P, S | uid://ddwj11r73bfhi | A40538E1A4883A085C4C8D26C884898EAE3A37A9C81E3D9D085395345B3A3040 |
| O | hakimi_constellation_opening.gd | 905 | P, S, W | uid://53jbwgkgmm0u | D7FBA595F9B4EC95AF0A67B9CE243EA81CE24D6925FE4C8CE0A7D0C4118EE110 |
| G | hakimi_constellation_gesture.gd | 1106 | S | uid://cm3o63s8p2m61 | 4242E12BCB6CE1C1C0ED34BBE65F59BA72EF70C5B354BC9F26D12204CA8B1E1D |

严格 F→O/W/G/P/S，O→W/P/S，W→P/S，G→S，P→S，S无上层；原门面UID字节不变，其他5UID值不变（LF/CRLF物理差异为Git正常换行）。PARTS/CHARMS/FAMILIES/OPENINGS原常量及IDS34+CHARMS29=63不变。原39测试方法AST逐一原样，新增3正向。R22旧开场两处draw_rect属于基线旧实现，未改旧开场；新增常驻代码无新draw_rect、负z_index或time_scale=0.0轨道，rim shader纯时钟默认0，无GLSL内置TIME/fragment直接乘COLOR。死资源零引用契约通过。

|签收源PNG|尺寸|有效区数|源SHA256|无损import SHA256|
|---|---|---:|---|---|
| hakimi_wraith_lunar_dial.png | 1024×1024 | 1 | 8025F6B737FC21F41CDC1089F3BAA21C51E88BAC3AE111EF4D987A9E3404655D | D83522C11BF221C1A4D8B42E60BB83817A510C32112A07424E816DF8545F2E00 |
| hakimi_status_motifs_a.png | 1254×1254 | 4 | F7E5F43B5893139E60803060C4745BCB5D06262A9A64F870ED7B98DF0ED86BE2 | D55B3D59FE012A2246CC3CDA9A8E726B9FD1633B4E8DFD46B5258222C3EDA783 |
| hakimi_status_motifs_b.png | 1254×1254 | 4 | 8FA185CD7680B0F29B459B7184EB72B5E6C5DD900172FE67BB1BC4D0F762B340 | 3A026AB562BD72444E23A7F6D8CB77263177C1C160E1DA0F6635BF0EA748A2DE |

独立读取3张RGBA8并核9区alpha>=10外框全部精确，区外无alpha>=10；源SHA与工单完全吻合。无损import参数块与four_motifs一致，compress/mode=0、mipmaps/generate=true、process/fix_alpha_border=true。空缓存真正导入新资源，实际ResourceLoader Texture2D与6脚本/rim shader/native Spine atlas,json均通过。未改原签收PNG/WAV。

## 7. Release、五组自动化、3 Godot探针

|项|通过|失败|跳过|exit|
|---|---:|---:|---:|---:|
|.NET9 Release|Build succeeded，0W/0E|0|0|0|
|SettingsUi|140|0|0|0|
|DamageImpact|53|0|0|0|
|IntentNumbers|418|0|0|0|
|CampfireMapRoutes|1701|0|0|0|
|StatusEffects|42（旧39+新增3）|0|0|0|
|**五套合计**|**2354**|**0**|**0**|**均0**|
|PoolCoverage.gd|998|0|0|0|
|GestureCadence.gd|两项动作采样通过|0|0|0|
|TemporaryAliases.gd|72|0|0|0|

附加3 Godot探针独立、不计入五套数。A/B冷导入均exit0、无警告或报错，真正产出独立 .spatlas/.spjson。初次旧A进入GPU时临时录像角标的夹具元组格式语法失败，保留日志，修正为GDScript数组以同一夹具SHA正式重跑 A/B；与业务无关，不放宽工单门。

精确实际路径缩写：QA=C:\Users\13531\AppData\Local\Temp\GeminiSilent-WO003BS2-QA-bfd8d5a-1514；GODOT=E:\WorkSpace\GeminiSilent\work\tools\godot-4.5.1\Godot_v4.5.1-stable_mono_win64\Godot_v4.5.1-stable_mono_win64_console.exe；DOT=E:\WorkSpace\GeminiSilent\work\tools\dotnet-9\dotnet.exe（SDK9.0.321 runtime9.0.23，进程内DOTNET_ROOT、DOTNET_ROLL_FORWARD=Major及PATH优先该SDK）；GM=D:\SteamLibrary\steamapps\common\Slay the Spire 2\data_sts2_windows_x86_64；BL=D:\SteamLibrary\steamapps\workshop\content\2868840\3737335127\BaseLib（只读DLL）；PY=C:\Users\13531\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe。

实际执行命令（精确argv/cwd/rc保留在A/B-commands.jsonl，A/B GPU夹具用相同源码）：

    git archive --format=tar -o QA/baseline.tar bfd8d5a64b10979bee45a3fb814e5a9970efecbf godot src tests tools docs/b06-wo002-anchors-and-catalog.json release/steam_workshop/manifest_template.json
    GODOT --headless --path QA/A/gpu --editor --import
    GODOT --headless --path QA/B/gpu --editor --import
    GODOT --path QA/A/gpu --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --max-fps 120 --single-window --position 32,32 --script res://gpu.gd
    GODOT --path QA/B/gpu --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --max-fps 120 --single-window --position 32,32 --script res://gpu.gd
    # 环境S2_MODE=matrix，S2_SIDE=A/B，S2_FRAMES=QA/<side>/frames；视频相同B argv，S2_MODE=video，S2_FRAMES=QA/B/video
    # 附加真实组件与佩戴：S2_MODE=geometry，S2_FRAMES=QA/<side>/geometry
    GODOT --path QA/B/gpu --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --max-fps 120 --single-window --position 32,32 --script res://geometry.gd
    GODOT --path QA/A/gpu --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --max-fps 120 --single-window --position 32,32 --script res://gate_only.gd
    GODOT --headless --path QA/B/gpu --fixed-fps 60 --script res://PoolCoverage.gd
    GODOT --headless --path QA/B/gpu --fixed-fps 60 --script res://GestureCadence.gd
    GODOT --headless --path QA/B/gpu --fixed-fps 60 --script res://TemporaryAliases.gd
    # cwd=QA/B/repo
    DOT build src/GeminiSilent.Mod/GeminiSilent.Mod.csproj -c Release -p:Sts2ManagedDir=GM -p:BaseLibDir=BL -p:NuGetAudit=false
    DOT run --project tests/SettingsUi/SettingsUi.csproj -c Release -p:Sts2ManagedDir=GM -p:BaseLibDir=BL -p:NuGetAudit=false
    DOT run --project tests/DamageImpact/Impact.csproj -c Release -p:Sts2ManagedDir=GM -p:BaseLibDir=BL -p:NuGetAudit=false
    DOT run --project tests/IntentNumbers/IntentNumbers.csproj -c Release -p:Sts2ManagedDir=GM -p:BaseLibDir=BL -p:NuGetAudit=false
    DOT run --project tests/CampfireMapRoutes/CampfireMapRoutes.csproj -c Release -p:Sts2ManagedDir=GM -p:BaseLibDir=BL -p:NuGetAudit=false
    PY -B tests/StatusEffects/test_status_effects.py -v
    PY -B QA/static.py
    PY -B QA/measure.py
    PY -B QA/geometry_metrics.py
    PY -B QA/encode.py
    PY -B QA/final_checks.py
    ffmpeg -hide_banner -loglevel warning -n -framerate 60 -start_number 0 -i QA/B/video/v%06d.png -frames:v 3030 -c:v libx264 -preset fast -crf 16 -pix_fmt yuv420p -movflags +faststart -an QA/wo003b_s2_showcase_60fps.mp4
    ffprobe -v error -count_frames -show_streams -show_format -of json QA/wo003b_s2_showcase_60fps.mp4

|沙盒|操作|退出码|实测耗时|
|---|---|---:|---:|
| A | import_content | 0 | 22.375s |
| A | gpu | 1 | 4.078s |
| A | gpu | 0 | 83.875s |
| B | import_content | 0 | 23.390s |
| B | PoolCoverage | 0 | 4.531s |
| B | GestureCadence | 0 | 2.516s |
| B | TemporaryAliases | 0 | 0.937s |
| B | release | 0 | 2.141s |
| B | SettingsUi | 0 | 1.437s |
| B | DamageImpact | 0 | 1.063s |
| B | IntentNumbers | 0 | 1.281s |
| B | CampfireMapRoutes | 0 | 1.406s |
| B | StatusEffects | 0 | 4.532s |
| B | gpu | 0 | 85.172s |
| B | video | 0 | 138.047s |
|B|geometry44（14组件+30佩戴图）|0|独立实跑|
|A|gate_only30|0|独立实跑|
|QA|static/measure/geometry_metrics/encode/final_checks|0|独立实跑|

## 8. 完整变动文件与合规

基线/候选源快照各1038/1044文件。11实际业务差异=5修改、6新增；其中3新增源PNG为Gemini事先落盘，3新增import为Godot生成；85个仅checkout/归档LF/CRLF物理差异，文本归一化内容相同，二进制PNG/WAV从不归一化。冻结候选全部现存文件哈希与工作树读回一致，Git diff --check无错误（仅下一次触碰LF改CRLF提示）。两份manifest保持1.0.9/affects_gameplay=false/dependencies=[]，无硬版本锁；没有C#、其他既有素材文件改动。

|M/A|路径|基线SHA256|候选SHA256|
|---|---|---|---|
| M | godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation.gd | 6E616A8E41D9F9D6D14D1D05B22EAC8CC4B2468AE83202256BFD64EB74C87F2B | 6600F385856136E8323F9B7DEF17825BFDE42C3C7B838FE766C06682EFA0D42D |
| M | godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_state.gd | 1665E0A10E268B73DA23E080692883D6FD3D078A788581CBC6C4A1E3CDEA99AD | 507315A4823D3106BC855BFB269D2893051F7991591558F041C3CBAD6409A3AA |
| M | godot/GeminiSilent/gemini_silent/scripts/hakimi_constellation_wardrobe.gd | EB044A801E0BA63C48A5D452D84F4F3303F9D074C7D140BDC00996C7E8D99F60 | A40538E1A4883A085C4C8D26C884898EAE3A37A9C81E3D9D085395345B3A3040 |
| M | godot/GeminiSilent/gemini_silent/shaders/hakimi_rim_light.gdshader | D5FF815330E42253342140A80EACC10295724FC238B57940FE7B6CF99522853D | E6CFD9CC6492316ED1F8AA83D5A0CB739DA7AB96CA8F8CF9719ED6CE2C214CEE |
| A | godot/GeminiSilent/gemini_silent/vfx_hd/hakimi_status_motifs_a.png | - | F7E5F43B5893139E60803060C4745BCB5D06262A9A64F870ED7B98DF0ED86BE2 |
| A | godot/GeminiSilent/gemini_silent/vfx_hd/hakimi_status_motifs_a.png.import | - | D55B3D59FE012A2246CC3CDA9A8E726B9FD1633B4E8DFD46B5258222C3EDA783 |
| A | godot/GeminiSilent/gemini_silent/vfx_hd/hakimi_status_motifs_b.png | - | 8FA185CD7680B0F29B459B7184EB72B5E6C5DD900172FE67BB1BC4D0F762B340 |
| A | godot/GeminiSilent/gemini_silent/vfx_hd/hakimi_status_motifs_b.png.import | - | 3A026AB562BD72444E23A7F6D8CB77263177C1C160E1DA0F6635BF0EA748A2DE |
| A | godot/GeminiSilent/gemini_silent/vfx_hd/hakimi_wraith_lunar_dial.png | - | 8025F6B737FC21F41CDC1089F3BAA21C51E88BAC3AE111EF4D987A9E3404655D |
| A | godot/GeminiSilent/gemini_silent/vfx_hd/hakimi_wraith_lunar_dial.png.import | - | D83522C11BF221C1A4D8B42E60BB83817A510C32112A07424E816DF8545F2E00 |
| M | tests/StatusEffects/test_status_effects.py | 8ACC9B4F5C4DD9C7BB9BF1777C083E755B9632E678DA90DDA1F5C96222B2E79C | CB272645236E885DD37F08737EEBE3E64D6E320F29F9985D3C3F24EC5B95A646 |

## 9. 证据、边界、移交

全部机器可读证据 work/dispatch/logs/wo003b_s2_verify/，含 metrics、conformance、geometry_evidence、supplement、video_evidence、两侧真实矩阵/动作mask和复跑夹具、冷导/编译/回归/GPU实际日志；原始帧保留在QA独立目录不加入分支。工单指定五件审片成品与本回执已写入并读回。没有业务代理之外的生产编辑、未提交/推送/main/PCK/Steam mods/发版/启动原游戏/隐藏内容或新增音频。测试覆盖固定真实GPU采样，不代表任意时长、视口、启动游戏实装或四席真实联机；脸ROI不代表所有耳发/UI。实际C06涂毒模板余量与既有4抗锯齿像素如实列出。**全部正式硬门通过；Gemini终审与GitHub备份待执行。**
