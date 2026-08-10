# Data Crawler — 架构说明

## 数据流
```
GMod 服务端钩子 → 按 tick 采样 → buffer 累积 → 批量 flush → data/crawler/*.csv
```

## 文件结构
```
data_crawler/
└── lua/
    └── autorun/
        └── crawler_v4/init.lua   # 采集主逻辑（服务端运行）
```

## 输出格式
### speed.csv（每 tick）
`time, speed2d, speed3d, vx, vy, vz, ground, alive, jump, duck, forward, back, left, right, move, water`

### physics.csv（仅变化时）
`time, nick, key, old, new` — key ∈ {RunSpeed, WalkSpeed, JumpPower, Gravity, StepSize, MaxSpeed, CrouchedWalkSpeed, DuckSpeed, UnDuckSpeed}

## 数据采集方式
- 速度：`ply:GetVelocity()`（2D/3D 长度 + 分量）
- 按键：`cmd:GetButtons()` 的 `IN_JUMP/IN_DUCK/IN_FORWARD/IN_BACK/IN_MOVELEFT/IN_MOVERIGHT`
- 状态：`IsOnGround()` / `Alive()` / `GetMoveType()` / `WaterLevel()`
- 采样节流：同帧 `t-lastSW < 0.01` 跳过，避免重复

## 依赖
- 仅 GMod 服务端，无第三方依赖
