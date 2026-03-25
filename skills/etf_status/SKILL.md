---
name: etf_status
description: 读取 ETF 监控数据，返回当前 ETF 套利机会状态。当用户询问"ETF机会"、"套利机会"、"查询机会"时自动调用。
triggers:
  - pattern: "ETF|etf"
    description: "检测ETF相关查询"
  - pattern: "机会|套利|折价|溢价"
    description: "检测套利机会查询"
  - pattern: "查询|行情|监控"
    description: "检测行情查询"
auto_invoke: false
examples:
  - "查询ETF机会"
  - "现在有什么套利机会"
  - "ETF监控数据"
---

# ETF Status Skill

读取 etf_tracker.log 中的最新监控数据，返回结构化的 ETF 套利机会信息。

## 快速使用

```bash
python3 scripts/etf_status.py
```

## 输出格式

返回 JSON 对象，包含：

```json
{
  "timestamp": "2026-03-08 23:23:45",
  "etf_count": 11,
  "top_opportunities": [
    {
      "code": "sh513330",
      "name": "纳斯达克ETF",
      "diff": 0.0052,
      "diff_pct": "+0.52%",
      "bid1": 1.234,
      "ask1": 1.235,
      "iopv": 1.228,
      "is_stale": false
    }
  ],
  "alerts": ["纳斯达克ETF 溢价 +0.52%"],
  "summary": "当前 11 只 ETF 监控中，最高溢价 +0.52%，最高折价 -0.31%"
}
```

## 字段说明

- `timestamp`: 数据采集时间
- `etf_count`: 监控 ETF 数量
- `top_opportunities`: 排序后的机会列表（按溢价/折价排序）
- `alerts`: 当前触发的预警列表
- `summary`: 简要总结文本

## 数据来源

数据来自 `/root/.openclaw/workspace/etf_tracker.log`，由 `etf_tracker.py` 实时更新。
