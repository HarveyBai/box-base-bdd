#!/bin/bash
# ============================================================
# run_arena.sh - 统一验收执行脚本（裁判 Agent）
#
# 用法:
#   ./arena/run_arena.sh team-a    # 验收 Team A
#   ./arena/run_arena.sh team-b    # 验收 Team B
#   ./arena/run_arena.sh all       # 依次验收全部团队
#
# 前置条件:
#   - Docker 已安装且运行
#   - Python 依赖已安装（uv run 可用）
# ============================================================

set -e

TEAM=${1:-all}
REPORT_DIR="reports"
CONTRACT_URL="http://localhost:8080"

# 颜色输出
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info()  { echo -e "${GREEN}[INFO]${NC}  $1"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

run_for_team() {
    local team=$1
    log_info "=========================================="
    log_info "开始验收 Team: ${team}"
    log_info "=========================================="

    # 1. 启动被测服务
    log_info "启动 ${team} 的 Docker 容器..."
    docker compose -f "submissions/${team}/docker-compose.yml" up -d --wait 2>/dev/null || true
    sleep 3  # 等待服务就绪

    # 健康检查
    for i in $(seq 1 10); do
        if curl -s "${CONTRACT_URL}/api/v1/users/forgot-password" -X POST -H "Content-Type: application/json" -d '{"email":"a@b.com"}' > /dev/null 2>&1; then
            log_info "服务已就绪"
            break
        fi
        log_warn "等待服务启动... (${i}/10)"
        sleep 2
    done

    rm -rf "${REPORT_DIR}/${team}"
    mkdir -p "${REPORT_DIR}/${team}"

    # 2. 重炮层：契约模糊测试
    log_info "--- 重炮层：契约模糊测试 (Schemathesis) ---"
    uv run schemathesis run \
        "contract/openapi.yaml" \
        --base-url "${CONTRACT_URL}" \
        --checks all \
        --hypothesis-max-examples 50 \
        --report "${REPORT_DIR}/${team}/contract-report.txt" \
        || log_warn "Schemathesis 发现契约违规（详见报告）"

    # 3. 业务层：BDD 行为验收
    log_info "--- 业务层：BDD 行为验收 (Behave) ---"
    cd acceptance
    uv run behave \
        --no-capture \
        -f plain \
        -o "../${REPORT_DIR}/${team}/bdd-report.txt" \
        || log_warn "BDD 测试存在失败（详见报告）"
    cd ..

    # 4. 停止服务
    log_info "停止 ${team} 容器..."
    docker compose -f "submissions/${team}/docker-compose.yml" down 2>/dev/null || true

    # 5. 打印摘要
    log_info "--- 验收摘要 (${team}) ---"
    echo "  Schemathesis 报告: ${REPORT_DIR}/${team}/contract-report.txt"
    echo "  BDD 报告:         ${REPORT_DIR}/${team}/bdd-report.txt"
    log_info "==========================================\n"
}

# 主流程
mkdir -p "${REPORT_DIR}"

if [ "$TEAM" = "all" ]; then
    run_for_team "team-a"
    run_for_team "team-b"
else
    run_for_team "$TEAM"
fi

log_info "全部验收完成！"
