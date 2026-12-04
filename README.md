# 羊羊大闯关

以银灰虎斑幼猫为原型的三关 3D 滚球跑酷。每局依次过关，前两关各选一项升级，效果保留到本局结束。赛道有连续地面和两侧护栏。转向、跳跃和碰撞只影响用时。首次操作开始计时，关间选择强化时暂停，通关后显示总用时和三关分段。

## 试玩

用 Godot 4.6 打开 `project.godot`，按 **F5** 运行。也可以在仓库目录执行：

```sh
godot --path .
godot --path . -- --seed=2718
```

| 按键 | 操作 |
|---|---|
| WASD / 方向键 | 滚动 |
| Shift | 制动 |
| Space | 接地时跳跃 |
| 1 / 2 / 3 | 在过关面板选择强化，也可点按钮 |
| R | 通关后重玩同一条路线 |
| T | 进入积木花园的单图计时，也可点击界面按钮 |
| N | 换种子，从第一关重新开始 |
| F1 | 显示物理后端、步频、峰值速度、加速度和位置 |

## 三关

1. **积木花园**。约 90 秒的完整赛道，开场绕挡板和过弯，接着穿过横移积木，第三段在加速道与常规道之间择路，最后利用起伏坡和弹板冲刺。两侧都有减速缓冲区。
2. **弹弹工坊**。从横移挡板之间找时机通过。
3. **彩虹坡道**。利用绿色加速带冲上坡道，另一侧是连续的缓降通道。

单图计时以固定种子开局，在本机保存最佳成绩。弹板版使用单独的成绩记录。当前版只为积木花园提供独立计时，另外两关沿用上一版的短赛道。

Godot 按种子生成圆角积木、装饰和障碍变化。云层与地面图案由着色器实时绘制。猫猫是随刚体翻滚的 3D 角色，脸部使用按银灰虎斑照片生成的贴图。

## 物理验证

球由 Godot 的 `RigidBody3D` 模拟，默认使用 Jolt、120 Hz 固定物理步长和连续碰撞检测。移动障碍用 `AnimatableBody3D`。F1 可以打开物理调试信息。

```sh
godot --headless --path . --fixed-fps 120 --script tests/run_courses.gd -- --seed=2718
godot --headless --path . --fixed-fps 120 --script tests/run_courses.gd -- --trial --inner
```

测试脚本通过正常驱动、制动和跳跃输入过终点，验证制动减速、升级结转和末关加速。通过某个种子说明脚本在该种子找到了可走的路线。画面、操控手感和其它种子需要单独评估。

## Web 版

[打开 GitHub Pages 试玩](https://frosttear.github.io/marble-run-lab/)

请使用支持 WebGL 2 的浏览器。手机上拖动左侧摇杆滚动，按住「刹车」制动，点「跳跃」起跳。触控支持同时操作摇杆和动作键，过关后直接点选升级。桌面点击游戏画面后使用键盘。推送到 `main` 会触发 GitHub Actions，使用 Godot 4.6.1 单线程 Web 模板重新导出并部署。

本地验证 Web 导出时，安装同版本的导出模板，然后执行：

```sh
mkdir -p build/web
godot --headless --path . --editor --import --quit
godot --headless --path . --export-release Web build/web/index.html
python3 -m http.server 8000 --directory build/web
```
