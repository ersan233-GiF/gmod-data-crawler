# Data Crawler — 高精度数据采集器

> 状态: **半成品 / 开发中** · 版本 v4.1

记录玩家运动速度与物理参数变化的 CSV 数据采集器。采用 **v3 buffer 模式**（兼容 srcds），高精度写入。

## 安装
将 `data_crawler` 文件夹放入 `garrysmod/addons/`。

## 输出
- `data/crawler/speed.csv` — 每 tick 记录: `time, speed2d, speed3d, vx, vy, vz, ground, alive, jump, duck, forward, back, left, right, move, water`
- `data/crawler/physics.csv` — 物理参数变化记录: `time, nick, key, old, new`
  - 跟踪: RunSpeed, WalkSpeed, JumpPower, Gravity, StepSize, MaxSpeed, CrouchedWalkSpeed, DuckSpeed, UnDuckSpeed

## 特性
- buffer 模式：50 行批量 flush + 1s 定时器兜底，避免 srcds 写入阻塞
- `ShutDown` 钩子兜底 flush
- 初始化延迟到 `CurTime()>2`，避免加载过早
- 按 SteamID64 跟踪每个玩家的物理变化

## 用途
- BHOP / 移动机制调试
- 物理参数变化审计
- AI 训练数据采集
