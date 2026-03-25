#!/usr/bin/env python3
"""
ETF Status Skill - 读取 ETF 监控数据并返回结构化 JSON
"""
import json
import os
from datetime import datetime

LOG_PATH = "/root/.openclaw/workspace/etf_tracker.log"
FALLBACK_PATH = "/root/.openclaw/workspace/etf_tracker_data.json"

def format_pct(val):
    """格式化为百分比字符串"""
    return f"{'+' if val > 0 else ''}{val*100:.2f}%"

def read_log_data():
    """读取日志文件中的最新数据"""
    # 首先尝试读取 JSON 数据文件
    if os.path.exists(FALLBACK_PATH):
        try:
            with open(FALLBACK_PATH, 'r', encoding='utf-8') as f:
                return json.load(f)
        except:
            pass
    
    # 尝试读取日志文件
    if os.path.exists(LOG_PATH):
        try:
            with open(LOG_PATH, 'r', encoding='utf-8') as f:
                content = f.read().strip()
                if not content:
                    return None
                # 尝试解析最后一行 JSON
                lines = content.strip().split('\n')
                for line in reversed(lines):
                    line = line.strip()
                    if line:
                        try:
                            return json.loads(line)
                        except:
                            continue
        except:
            pass
    
    return None

def get_etf_status():
    """获取 ETF 状态并返回结构化数据"""
    data = read_log_data()
    
    if not data:
        return {
            "success": False,
            "error": "暂无监控数据",
            "timestamp": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            "etf_count": 0,
            "top_opportunities": [],
            "alerts": [],
            "summary": "ETF 监控数据尚未初始化，请等待 etf_tracker.py 启动"
        }
    
    # 提取 ETF 数据
    etfs = data.get("etfs", [])
    timestamp = data.get("timestamp", datetime.now().strftime("%Y-%m-%d %H:%M:%S"))
    
    # 排序：溢价从高到低
    sorted_etfs = sorted(etfs, key=lambda x: x.get("diff", 0), reverse=True)
    
    # 提取前 5 个机会
    top_opportunities = []
    for e in sorted_etfs[:5]:
        top_opportunities.append({
            "code": e.get("code", ""),
            "name": e.get("name", ""),
            "diff": e.get("diff", 0),
            "diff_pct": format_pct(e.get("diff", 0)),
            "bid1": e.get("bid1", 0),
            "ask1": e.get("ask1", 0),
            "iopv": e.get("iopv", 0),
            "is_stale": e.get("is_stale", False)
        })
    
    # 生成预警
    alerts = []
    threshold = 0.005  # 0.5%
    for e in etfs:
        diff = e.get("diff", 0)
        name = e.get("name", "")
        if abs(diff) >= threshold:
            icon = "🔴" if diff > 0 else "🟢"
            alerts.append(f"{icon} {name} {'溢价' if diff > 0 else '折价'} {format_pct(diff)}")
    
    # 生成摘要
    if etfs:
        max_premium = max(e.get("diff", 0) for e in etfs)
        min_premium = min(e.get("diff", 0) for e in etfs)
        summary = f"当前 {len(etfs)} 只 ETF 监控中，最高溢价 {format_pct(max_premium)}，最高折价 {format_pct(min_premium)}"
    else:
        summary = "暂无 ETF 数据"
    
    return {
        "success": True,
        "timestamp": timestamp,
        "etf_count": len(etfs),
        "top_opportunities": top_opportunities,
        "alerts": alerts[:5],  # 最多 5 条预警
        "summary": summary
    }

if __name__ == "__main__":
    result = get_etf_status()
    print(json.dumps(result, ensure_ascii=False, indent=2))
