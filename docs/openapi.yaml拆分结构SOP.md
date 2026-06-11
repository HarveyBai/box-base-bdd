# 契约拆分 SOP — 从单文件 openapi.yaml 迁移到 \$ref 拆分结构

> 本 SOP 是 AGENTS.md 的配套作业指南，存放路径建议：docs/sops/contract-split.md
> 适用对象：架构师 Agent（主执行）、裁判 Agent（迁移前后等价性验证）、总负责人（拍板与验收）
> 核心原则：**逻辑单一真相源不变，物理结构按需拆分**；迁移过程必须做到契约语义零变化、所有下游验收工具零感知。

---

## 0. 启动前置条件（缺一不可）

1. 由总负责人**显式触发**本 SOP，单方面由架构师 Agent 启动迁移视为越权。
2. 当前 contract/openapi.yaml 必须能通过 Schemathesis 与 Spectral lint 校验，**禁止**在“坏契约”状态下启动拆分。
3. 主分支当前 CI 全绿（业务层 + 重炮层），作为迁移前的**基线快照**。
4. 仓库已安装或可临时调用以下工具（按命令规范走 pnpm dlx / npx / uv run）：
    - redocly cli（用于 bundle 与 lint）
    - swagger-cli（备选 bundle 工具，用于交叉验证）
    - openapi-diff 或 oasdiff（用于语义等价性比对）
5. 当前没有进行中的契约变更分支；若有，必须先合并或废弃，**严禁**拆分与功能变更同时进行。

---

## 1. 触发信号判定（达到任一即可申请拆分）

由架构师 Agent 在每次提交契约改动时主动检查并在 commit message 中标注当前指标。出现下列任一信号时，向总负责人提交《契约拆分申请》：

1. contract/openapi.yaml 单文件行数 > 1500。
2. components/schemas 下的内联 schema 数量 ≥ 15 个。
3. paths 下不同业务模块（按一级路径分组，如 /auth、/order、/payment）数量 ≥ 5。
4. 近 14 天内，两个或以上 Agent 在该文件上发生 git 合并冲突 ≥ 2 次。
5. Schemathesis 或 IDE 加载 / 校验该文件耗时 > 10 秒。
6. 出现“查找一个 schema 需要 grep 而非直接定位”的体感卡顿（由架构师 Agent 主观判定，需在申请中举例 ≥ 2 处）。

---

## 2. 拆分申请模板（架构师 Agent → 总负责人）

提交位置：me/contract-split-request-YYYYMMDD.md（私有目录，避免开发 Agent 干扰）

申请必须包含以下字段：

- 当前契约规模指标（行数、schema 数、模块数、最近冲突次数）
- 命中的触发信号编号
- 预计拆分后的目录结构草图
- 预计迁移耗时与窗口期建议（必须避开探针下发期）
- 风险评估（至少列出 3 条潜在风险与对应缓解措施）

总负责人批复后，方可进入第 3 章。**未经批复擅自拆分的提交，裁判 Agent 直接驳回。​**

---

## 3. 标准迁移流程（共 9 步，必须按序执行）

### 步骤 1：建立迁移分支与基线

    git checkout -b chore/contract-split-YYYYMMDD
    cp contract/openapi.yaml contract/.openapi.legacy.yaml.bak

- 备份文件 .openapi.legacy.yaml.bak 作为最终等价性比对的“黄金版本”，迁移完成后删除。
- 此分支**禁止**夹带任何业务变更，提交说明必须以 chore(contract): 开头。

### 步骤 2：固化迁移前的验收快照

由裁判 Agent 在迁移分支上跑一次完整验收：

    bash arena/run_arena.sh ../submissions/team-a
    bash arena/run_arena.sh ../submissions/team-b

- 将 reports/ 下的输出复制到 me/baseline-before-split/ 留档。
- 此快照是迁移成功的判定基准：**迁移后所有指标必须与此快照位级一致**（业务通过率、契约合规率、用例总数、错误码分布）。

### 步骤 3：建立目标目录骨架（不动原文件）

    cd contract
    mkdir -p paths components/schemas components/responses components/parameters

- 此步骤只创建空目录与占位 README.md，原 openapi.yaml 保持不动。
- 提交一次，commit message：chore(contract): 创建拆分目录骨架。

### 步骤 4：先拆 components/schemas（最低风险优先）

按以下顺序逐个外提，每提取一个 schema 单独提交一次：

1. 找到 openapi.yaml 中 components.schemas 下的某个 schema（如 User）。
2. 在 contract/components/schemas/User.yaml 中创建独立文件，**直接以该 schema 的内容为根**（不要再包一层 User: 键名）。
3. 在 openapi.yaml 中将原位置改为：

        User:
          \$ref: './components/schemas/User.yaml'

4. 运行验证三连（见步骤 7），通过后单独提交一次。

**提取顺序建议**：先提叶子 schema（不引用其他 schema 的，如 Error、Pagination），再提中间层（引用了叶子的，如 User），最后提复合 schema（如 OrderWithUser）。这样每一步的 \$ref 解析链都最短，出错容易定位。

### 步骤 5：拆 components/responses 与 components/parameters

同步骤 4 的方法，把复用次数 ≥ 2 的 response 与 parameter 外提。**复用次数 = 1 的暂不外提**，避免过度拆分制造无意义的小文件。

### 步骤 6：按业务模块拆 paths

paths 拆分比 components 风险高，必须按业务模块整体迁移，不要按单个 path 切碎。

1. 识别业务模块边界：按一级路径前缀分组（如 /api/v1/auth/* 归 auth、/api/v1/orders/* 归 order）。
2. 在 contract/paths/auth.yaml 中**以路径段为根键**组织内容，例如：

        register:
          post:
            summary: 用户注册
            ...
        login:
          post:
            summary: 用户登录
            ...

3. 在 openapi.yaml 的 paths 下改为：

        /api/v1/register:
          \$ref: './paths/auth.yaml#/register'
        /api/v1/login:
          \$ref: './paths/auth.yaml#/login'

4. 每完成一个模块跑一次步骤 7 的验证三连，通过后提交一次。

### 步骤 7：每步必做的「验证三连」

每一次外提（无论 schema、response、path），完成后立刻执行三件事，全部通过方可 commit：

**1. 语法校验：​**

    pnpm dlx @redocly/cli lint contract/openapi.yaml

预期：无 error，warning ≤ 迁移前基线。

**2. Bundle 等价性验证（核心）：​**

    pnpm dlx @redocly/cli bundle contract/openapi.yaml -o contract/dist/openapi.bundled.yaml
    pnpm dlx oasdiff diff contract/.openapi.legacy.yaml.bak contract/dist/openapi.bundled.yaml --format text

预期：oasdiff 输出 **No changes**。一旦出现任何 breaking 或 non-breaking 差异，立刻回滚本次提交并排查。

**3. 验收回归：​**

    bash arena/run_arena.sh ../submissions/team-a

预期：与 me/baseline-before-split/ 的报告**位级一致**（用例数、通过数、错误码分布）。任何漂移都视为迁移引入了语义变化，必须回滚。

### 步骤 8：在 CI 中加入 bundle 步骤

迁移完成（所有 schema 与 paths 已外提）后，修改 arena/github_actions.yml，在执行 Schemathesis 之前插入 bundle 任务：

- 步骤名：Bundle OpenAPI Contract
- 命令：pnpm dlx @redocly/cli bundle contract/openapi.yaml -o contract/dist/openapi.bundled.yaml
- 后续 Schemathesis 命令的契约路径改为 contract/dist/openapi.bundled.yaml
- BDD 胶水代码若有读取契约的逻辑，统一改为读取 dist 产物

同时在 .gitignore 中加入 contract/dist/，bundle 产物**只在 CI 生成，不入库**。

### 步骤 9：清理与封板

1. 删除 contract/.openapi.legacy.yaml.bak。
2. 在 contract/README.md 中写明拆分后的目录约定与引用纪律（叶子规则、禁止循环引用、命名规范）。
3. 更新 AGENTS.md 第 2 节目录宪法（如需）与第 5 节工具链标准，加入 redocly bundle 的位置。
4. 提 PR 给总负责人，PR 描述必须附带：
    - 步骤 2 的迁移前快照
    - 步骤 7 最后一次验证三连的输出
    - oasdiff 的最终 No changes 证据
5. 总负责人合入 main 后，向所有开发 Agent 广播拆分完成通知，附新的目录结构说明。

---

## 4. 拆分后的引用纪律（永久生效，写入 AGENTS.md 架构师 Agent 行为约束）

1. **叶子规则**：components/schemas 下的 schema 是叶子，只能被 paths/ 或同目录其他 schema 引用，**禁止**反向引用 paths/ 中的内容。
2. **横向禁引**：paths/ 下的不同业务模块文件之间禁止互相 \$ref；如出现复用需求，一律将共享部分提取至 components/。
3. **单根原则**：每个 schema 文件的内容必须是该 schema 的根定义本身，**禁止**在文件内嵌套多个并列 schema。
4. **命名一致**：schema 文件名 = schema 名 = PascalCase（User.yaml 而非 user.yaml）；path 文件名 = 业务模块名 = kebab-case（auth.yaml、order-payment.yaml）。
5. **禁止远程 \$ref**：所有引用必须是相对路径的本地文件引用，**禁止**引用 http(s):// 远程 schema，避免外部依赖污染契约。
6. **新增 schema 流程**：默认在 components/schemas 下独立成文件，**禁止**在 openapi.yaml 主入口中内联新 schema，保持主入口的“极薄”特性。

---

## 5. 回滚预案（任何步骤失败时执行）

1. 立即停止后续提交，**禁止**在不一致状态下继续推进。
2. 执行 git reset --hard 回到本次迁移分支的上一个绿灯提交。
3. 在 me/contract-split-incident-YYYYMMDD.md 中记录失败步骤、错误信息、oasdiff 差异输出。
4. 评估是否为工具问题（如 redocly 版本不兼容）或语义问题（如某个 schema 存在隐式循环引用）。
5. 修复后从最近的绿灯提交点继续，**禁止**直接放弃迁移转而修改原始单文件——因为此时单文件可能已被部分修改污染。
6. 若三次回滚仍无法推进，向总负责人提交《拆分中止申请》，申请回到迁移前的基线分支并放弃本次拆分窗口。

---

## 6. 验收清单（总负责人合入前必查）

- [ ] 步骤 7 验证三连在每次提交后均通过，commit 历史可追溯
- [ ] 最终 oasdiff 比对结果为 No changes
- [ ] 步骤 2 的基线快照与最终验收快照位级一致
- [ ] CI 已切换为消费 dist/openapi.bundled.yaml
- [ ] contract/README.md 已写明拆分约定
- [ ] AGENTS.md 第 4 节"引用纪律"已写入或更新
- [ ] 所有备份文件（.bak、baseline-before-split/）已清理或归档至 me/
- [ ] 开发 Agent 收到拆分完成广播

任一项未达成，PR 不予合入。

---

## 7. 反模式警示（拆分过程中容易踩的坑）

1. **拆分夹带变更**：在迁移 PR 中顺手"优化"某个 schema 字段名或错误码——这是最常见的事故源。任何语义变化都必须走独立的契约变更流程，**禁止**与拆分混合。
2. **过度拆分**：把每个 response、每个 parameter 都拆成独立文件，导致几十个 5 行小文件，反而比单文件更难导航。坚持"复用 ≥ 2 才外提"的纪律。
3. **bundle 产物入库**：dist/ 提交到 git 会导致每次 CI 都有 diff 噪音，且容易出现"源文件与 bundle 不一致"的离奇 bug。**dist/ 必须 gitignore。​**
4. **跳过 oasdiff**：仅靠"测试还能跑过"判断等价性是不够的，因为现有测试不一定覆盖契约的所有角落。oasdiff 是迁移正确性的最后一道闸。
5. **拆分窗口期与探针下发重合**：探针变更要求"先改契约触发预期红灯"，而拆分要求"契约语义零变化"，两者同时进行会让裁判 Agent 无法判断红灯归属。**必须错峰进行。​**

---

*本 SOP 一旦执行完成，单文件 openapi.yaml 的时代结束；所有后续契约变更均按拆分后结构进行，不再回退。如未来需要进一步引入 BFF 拆分（按终端拆契约库），将由独立 SOP《BFF 契约拆分》定义，本 SOP 不覆盖该场景。*
