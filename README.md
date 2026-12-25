# EmberDungeon

2D 俯视角割草 ARPG 原型，Godot 4.3（Mobile 渲染器），竖屏 720×1280。
玩法参考《流放之路》的核心逻辑（技能连带、清怪刷图、等级成长、伤害飘字），美术与文案全部原创，不含任何原作素材。

## 已实现

- 左下角虚拟摇杆移动（PC 上用 WASD 或方向键）
- 自动锁定最近敌人，发射闪电箭
- 命中后闪电在敌人之间**连锁跳跃**（初始 2 次连锁，每 3 级 +1）
- 敌人环形刷新，随时间变快、变强，精英怪概率递增
- 接触伤害、受伤闪红、死亡结算
- 击杀得分、金币、经验，升级提升伤害 / 攻速 / 投射物数量 / 回血
- 伤害飘字、经验飘字、闪电弧线特效
- 游戏结束与点击重开

## 运行

1. 用 Godot 4.3 打开本目录（`project.godot`）
2. F5 运行
3. 电脑：WASD 移动；手机：按住屏幕左侧拖动

## 打包 APK

仓库已带 GitHub Actions 工作流 `.github/workflows/build-android.yml`：

1. 推到 `main` 分支，或手动 Run workflow
2. 构建完成后在该次运行页面底部 **Artifacts** 下载 `EmberDungeon-apk`
3. 解压得到 `EmberDungeon.apk`，安装到手机

工作流做这几件事：装 JDK 17 → 装 Godot 4.3 与导出模板 → 装 Android SDK（platform 34 / build-tools 34）→ 生成调试签名 → 配置 Godot 的 SDK 路径 → `--export-debug` 导出 APK。

> 产出的是 **debug 签名** 安装包，适合自己测试；上架需要另配 release keystore。

## 结构

```
project.godot            项目配置
export_presets.cfg       Android 导出预设
Main.tscn                主场景（只有根节点，内容全部代码生成）
scripts/Main.gd          竞技场、刷怪、HUD、结算
scripts/Player.gd        移动、自动攻击、升级
scripts/Projectile.gd    闪电箭与连锁
scripts/Enemy.gd         追击、接触伤害、死亡奖励
scripts/Bolt.gd          闪电弧线特效
scripts/Popup.gd         伤害飘字
scripts/Joystick.gd      虚拟摇杆绘制
scripts/Grid.gd          背景网格
```

## 已知限制 / 下一步

- HUD 目前用英文，因为默认字体不含中文字形；要中文界面需在项目里加入 CJK 字体（如思源黑体）并在 `Main.gd` 的 Label 上设置 `theme_override_fonts/font`
- 还没有装备词缀、天赋树、地图分阶（异界）、存档
- 技能只有一种（闪电箭 + 连锁），后续可加点燃/流血/召唤/旋风斩

## 版权

代码为原创实现；《流放之路》（Path of Exile）相关名称、美术、音效、剧情、文案均未使用。
