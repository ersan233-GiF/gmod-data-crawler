# Data Crawler — 开发心得与经验

> 版本 v4.1 · 高精度数据采集器

## 项目定位
记录玩家运动速度与物理参数变化的 CSV 数据采集器，用于移动机制调试、物理参数审计、AI 训练数据采集。

## 核心技术要点
- **v3 buffer 模式**（srcds 兼容）：每 50 行批量 flush + 1s 定时器兜底，避免 srcds 的文件写入阻塞/掉帧。这是从单行写入升级到 buffer 的核心动机。
- **双文件输出**：
  - `speed.csv` — 每 tick 记录速度/按键/状态（16 字段）
  - `physics.csv` — 仅记录**变化**（RunSpeed/JumpPower/Gravity 等 9 项，变化 >0.001 才写）
- **按 SteamID64 跟踪**：每个玩家独立物理状态表，重连不清空判断。

## 关键实现细节
- 初始化延迟到 `CurTime() > 2`：过早加载时 `game.GetMap()` / `GAMEMODE` 可能未就绪，表头会写错。
- `ShutDown` 钩子 + 定时器双保险 flush，防止退出丢数据。
- 表头含 `map` / `mode` 元信息，方便事后区分数据集。

## 踩过的坑
1. **srcds 写入阻塞**：旧版每 tick 单行 `file.Append` 在高频下卡顿 → 改 buffer 批量写，吞吐提升明显。
2. **表头写入时机**：`timer.Simple(0, init)` 仍可能太早 → 增加 `Think` 兜底（`CurTime()>2`）。
3. **物理参数判定**：用 `math.abs(prev-cur)>0.001` 过滤浮点噪声，只记录真实变化。

## 下一步规划
- [ ] 与 `gmod-lidar-server` 时间戳对齐，实现"点云+运动"多模态数据
- [ ] 增加事件标记（跳杀/死亡/切图时间戳）
- [ ] 输出格式可选（CSV → Parquet/JSONL）

## 关联仓库
- `gmod-lidar-core` / `gmod-lidar-server` — 点云数据（可叠加）
- `gmod-game-bridge` — 远程控制采样开关
