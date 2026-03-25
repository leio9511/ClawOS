#!/bin/bash
# 报告生成函数库

# 颜色定义（仅在终端显示）
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 初始化报告文件
init_report() {
    local report_file=$1
    echo "" > "$report_file"
}

# 日志：信息
log_info() {
    local message=$1
    local report_file=$2
    echo "[INFO] $(date '+%H:%M:%S') $message" | tee -a "$report_file"
}

# 日志：成功
log_success() {
    local message=$1
    local report_file=$2
    echo -e "${GREEN}[PASS]${NC} $(date '+%H:%M:%S') $message" | tee -a "$report_file"
}

# 日志：错误
log_error() {
    local message=$1
    local report_file=$2
    echo -e "${RED}[FAIL]${NC} $(date '+%H:%M:%S') $message" | tee -a "$report_file"
}

# 日志：警告
log_warning() {
    local message=$1
    local report_file=$2
    echo -e "${YELLOW}[WARN]${NC} $(date '+%H:%M:%S') $message" | tee -a "$report_file"
}

# 日志：章节标题
log_section() {
    local title=$1
    local report_file=$2
    echo "" | tee -a "$report_file"
    echo -e "${BLUE}========== $title ==========${NC}" | tee -a "$report_file"
}

# 生成 HTML 报告（可选）
generate_html_report() {
    local log_file=$1
    local html_file="${log_file%.log}.html"
    
    cat > "$html_file" << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>Lobster Launcher Smoke Test Report</title>
    <style>
        body { font-family: monospace; padding: 20px; background: #1e1e1e; color: #d4d4d4; }
        .pass { color: #4ec9b0; }
        .fail { color: #f14c4c; }
        .warn { color: #dcdcaa; }
        .info { color: #9cdcfe; }
        .section { color: #569cd6; font-weight: bold; margin-top: 20px; }
    </style>
</head>
<body>
    <h1>🦞 Lobster Launcher Smoke Test Report</h1>
    <pre>
EOF
    
    # 转换日志为 HTML
    sed 's/\[PASS\]/<span class="pass">[PASS]<\/span>/g' "$log_file" | \
    sed 's/\[FAIL\]/<span class="fail">[FAIL]<\/span>/g' | \
    sed 's/\[WARN\]/<span class="warn">[WARN]<\/span>/g' | \
    sed 's/\[INFO\]/<span class="info">[INFO]<\/span>/g' | \
    sed 's/========== \(.*\) ==========/<span class="section">========== \1 ==========<\/span>/g' \
    >> "$html_file"
    
    echo -e "    </pre>\n</body>\n</html>" >> "$html_file"
    
    log_info "HTML 报告已生成: $html_file" "$log_file"
}
