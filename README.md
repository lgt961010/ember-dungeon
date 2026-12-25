# EmberDungeon

2D 俯视角割草 ARPG 原型，Godot 4.3（Mobile 渲染器），**横屏 1280×720**，中文界面。
玩法参考《流放之路》的核心逻辑（技能连带、清怪刷图、词缀装备、天赋成长、首领波次），美术与文案全部原创，不含任何原作素材。

## 已实现

- **横屏**手机操作：屏幕左半区拖动即摇杆（PC 用 WASD / 方向键）
- 自动锁定最近敌人发射闪电箭，命中后在怪堆里**连锁跳跃**
- **中文 HUD**：击杀 / 分数 / 金币 / 等级、生命条、经验条、首领血条
- **天赋三选一**：每次升级暂停并弹出三张随机天赋卡，点击选择（伤害、施法速度、弹道、连锁、移速、生命、拾取与金币）
- **词缀装备掉落**：白 / 蓝 / 金三档稀有度，1~3 条词缀（锋锐、急速、疾风、坚韧、贪婪、暴虐、迅雷、散射），靠近自动吸附并生效
- **首领波次**：开跑 40 秒刷第一位「深渊领主」，之后每 45 秒一位，血量与强度递增，屏幕顶部显示首领血条；击杀保底掉 1 件金装 + 一地金币
- 暴击（初始 5%，暴击伤害 ×2）、金币拾取、伤害飘字（暴击单独配色）
- 死亡结算与点击重开

## 运行

```bash
pip install fonttools && python3 tools/make_font.py   # 首次必须先生成中文字体子集
```

然后用 Godot 4.3 打开目录（`project.godot`），F5 运行。

> 字体不入库：`assets/font_sc.ttf` 是脚本从 Noto Sans SC 裁出来的子集（约 42 KB，只含游戏实际用到的字形）。改了界面文案后要重新跑一次脚本，否则新字可能显示成方块。

## 打包 APK

推送到 `main` 或手动 Run workflow，GitHub Actions 会：装 JDK 17 → 下载 Godot 4.3 + 导出模板 + Android SDK 原件 → 生成中文字体 → 配置 SDK 与调试签名 → `--export-debug` 导出 APK → 上传 artifact（`EmberDungeon-apk`）。

产出是 **debug 签名**，自己装没问题，上架要另配 release keystore。

## 结构

```
project.godot            项目配置（横屏 1280×720、ETC2/ASTC 导入）
export_presets.cfg       Android 导出预设（arm64-v8a）
Main.tscn                主场景（只有根节点，内容全部代码生成）
scripts/Main.gd          竞技场、HUD、刷怪、掉落、天赋卡、首领循环
scripts/Player.gd        移动、自动攻击、天赋与装备加成、暴击
scripts/Projectile.gd    闪电箭与连锁
scripts/Enemy.gd         小怪 / 精英 / 首领，接触伤害与掉落
scripts/Drop.gd          金币与装备掉落（吸附拾取）
scripts/Popup.gd         飘字
scripts/Bolt.gd          闪电弧线
scripts/Joystick.gd      虚拟摇杆
scripts/Grid.gd          背景网格
scripts/Ui.gd            字体与配色、Label 工厂
tools/make_font.py       中文字体子集生成
```

## 已知限制 / 下一步

- 没有背包与装备栏，装备是「捡到即生效」的即时成长
- 没有天赋树分支、没有地图分阶（异界）、没有存档
- 技能只有闪电箭一种，点燃 / 流血 / 召唤 / 旋风斩都还没做
- 音效与背景音乐还没接

## 版权

代码为原创实现；《流放之路》（Path of Exile）相关名称、美术、音效、剧情、文案均未使用。
