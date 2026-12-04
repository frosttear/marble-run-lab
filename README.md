# Tabby Trail · 猫猫球跑酷

以银灰虎斑幼猫为原型的三关 3D 滚球跑酷。每局依次过关，前两关各选一项升级，效果保留到本局结束。掉落时按原种子自动重试当前关，保留已选升级并累计重试数。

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
| R | 重试当前关，或在通关面板重玩同一个种子 |
| N | 换种子，从第一关重新开始 |
| F1 | 显示物理后端、步频、峰值速度、加速度和位置 |

## 三关

1. **Brake Line**。下坡、窄桥和侧向挡块，适合观察下坡加速、制动和接缝。
2. **Cross Current**。移动挡板和横移渡台，适合观察动态接触与起跳时机。
3. **Long Flight**。绿色加速条、起跳坡、断口和落地面，适合观察冲量、飞行轨迹与高速碰撞。

赛道骨架固定。种子改变窄桥宽度、挡块方向、移动障碍相位与速度、末关断口长度及每关调色。猫猫球是按银灰虎斑参考制作的低多边形 3D 角色，模型随刚体真实翻滚。三关采用悬空花园、机械渡台和晶石夜空三套布景，场景装饰由 Godot 生成。

## 物理验证

球由 Godot 的 `RigidBody3D` 模拟，默认使用 Jolt、120 Hz 固定物理步长和连续碰撞检测。移动障碍和渡台用 `AnimatableBody3D`。游戏输出每关耗时、峰值速度和重试次数。HUD 加速度基于相邻物理步的速度差，碰撞时会出现瞬时峰值。

```sh
godot --headless --path . --fixed-fps 120 --script tests/run_courses.gd -- --seed=2718
```

测试脚本通过正常驱动、制动和跳跃输入过终点，验证制动减速、升级结转和末关加速。通过某个种子说明脚本在该种子找到了可走的路线。画面、操控手感和其它种子需要单独评估。

## Web 版

[打开 GitHub Pages 试玩](https://frosttear.github.io/marble-run-lab/)

请使用支持 WebGL 2 的浏览器。手机上拖动左侧摇杆滚动，按住 BRAKE 制动，点 HOP 跳跃。触控支持同时操作摇杆和动作键，过关后直接点选升级。桌面点击游戏画面后使用键盘。推送到 `main` 会触发 GitHub Actions，使用 Godot 4.6.1 单线程 Web 模板重新导出并部署。

本地验证 Web 导出时，安装同版本的导出模板，然后执行：

```sh
mkdir -p build/web
godot --headless --path . --editor --import --quit
godot --headless --path . --export-release Web build/web/index.html
python3 -m http.server 8000 --directory build/web
```
