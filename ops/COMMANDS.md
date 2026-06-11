# COMMANDS.md — 常用命令备忘

## 项目命令

```sh
# 启动模拟服务器
npx prism mock contract/api.yaml
# 运行 BDD 业务测试
# cd acceptance
uv run behave tests/
# 运行契约模糊测试（重炮）：
uv run schemathesis run http://localhost:4010/openapi.json


# 安装所有依赖（npm + pip）
mise run setup

# 注意：Team A 和 Team B 都占用 8080 端口，不能同时启动。
# arena-a / arena-b 是一键式操作，会自动打开新窗口启动服务 → 等待 3 秒 → 跑 BDD + 模糊测试 → 杀掉进程。

# 启动 Team A (Node.js) → :8080
mise run team-a	
# 启动 Team B (Python) → :8080
mise run team-b

# 跑 BDD 验收（需先启动服务）
mise run bdd
# 跑契约模糊测试（需先启动服务）
mise run fuzz

# 一键验收 Team A：启动→测试→停止
mise run arena-a	
# 一键验收 Team B：启动→测试→停止
mise run arena-b	
# Mock 热身（端口 4010，非正式验收）
mise run prism	

```

### Docker环境

```sh
# 启动 Team A 的真实服务
docker compose -f submissions/team-a/docker-compose.yml up -d

# 启动 Team B 的真实服务
docker compose -f submissions/team-b/docker-compose.yml up -d

# 等几秒后跑 BDD 验收
cd acceptance && uv run behave && cd ..

# 跑契约模糊测试
uv run schemathesis run contract/openapi.yaml --base-url http://localhost:8080

# 用 arena 脚本一键验收
bash arena/run_arena.sh team-b

# 停止
docker compose -f submissions/team-b/docker-compose.yml down

```

--- 

## git仓库

### ssh agent配置，解决每次push都输入密码的问题

```bash
Get-Service ssh-agent     # 确认服务状态是 Running
Start-Service ssh-agent   # 启动服务
# Set-Service -Name ssh-agent -StartupType Automatic

ssh-add -l
ssh-add $env:USERPROFILE\.ssh\id_rsa_320312396
```


### 清理node进程

```powershell
# 查看所有 node 相关进程
Get-Process | Where-Object { $_.ProcessName -like "*node*" } | Format-Table Id, ProcessName, StartTime

# 如果看到多个 node.exe,挑老的那个杀掉(替换 PID)
Stop-Process -Id <老进程的PID> -Force
```

### node加速

```sh
npm install -g @tencent-ai/codebuddy-code --registry https://registry.npmmirror.com

set PATH=C:\Users\baihw\AppData\Local\mise\installs\node\22.22.3;%PATH% && codebuddy --serve --port 8080

```

