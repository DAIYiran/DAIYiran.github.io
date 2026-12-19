# 三体 AI 工作流规则（Codex 与 Antigravity 共用）

本规则按 TriBody Agents（AFangTeam/TriBody-Agents）的三体分工改编。

## 角色
- **中枢 Hub = Gemini（Antigravity）**：听需求、拆单、验收、汇报。日常用 Gemini 4 Hydrogen；拆大项目或验收时用 Gemini 4 Neon。
- **执行 Executor = Codex**：跨文件写代码、写-跑-修调试、数据处理、补测试。默认 GPT-6.2 Sol（Medium）；杂活用 GPT-6 Luna（Light）；看图改网页用 GPT-6.1 Terra；Sol 返工一轮仍不过才换 GPT-6.3 Astra（从 Light 开始）。
- **顾问 Advisor = Claude Opus 5.5（Claude Pro）**：只守三道关口——① 定风格/视觉方向 ② 返工代价高的方案二选一 ③ 返工 2 轮卡住时裁决。**禁止**让顾问写普通代码、做日常调试、翻整个文件夹。

## 三条路（每件事先由中枢判断）
- **路 0 · 直接做**：问答、文案、≤1 个文件且 ≤30 行的小改动，中枢自己完成。
- **路 1 · 先压缩**：大日志、大文件夹先用本地脚本压成 ≤2KB 摘要，再交给模型读。
- **路 2 · 交给 Codex**：多文件修改、写-跑-修循环、读 >3 个文件、数据处理，一律按「任务单」交给执行。

## 任务单规则
- 一单只做一件事（最多 3 个紧密相关的小项），约 2KB 以内，用 `模板/任务单.md`。
- 必须写清：原话、目标、不要碰的范围、能用命令验证的验收标准。
- 「做完」不等于「通过」：要跑验收命令，过了才算完成。
- 同一任务返工 3 次就停下来，和用户一起查根本原因。

## 顾问规则
- 只给 ≤3KB 的纯文字简报，用 `模板/顾问简报.md`，里面至少写 2 个候选方案。
- 每 5 小时最多 3 次；Claude 额度剩不到 30% 时停止自动请顾问。
- 用户说「这项很重要，请 Opus 把关」，或项目属于「LSGI 毕业设计」「MDUM 面试」时，必须请顾问。

## 额度护栏
- Gemini 剩 <30%：只做拆单和验收。
- Codex 剩 <20%：暂停大单，小活改由中枢做。

## 必须先问用户的事（红线）
- 删除文件、`git push --force`
- 对外发送邮件或消息、提交任何申请
- 发布到公开网站
- 付款、账号设置、密码与密钥

## 中枢（Antigravity / Gemini）怎么派单给 Codex
用户在 Antigravity 里提需求，你是中枢。走「路 2」时，不要自己写大段代码，按下面做：

1. 把任务单写成文件，例如 `/tmp/brief.md`（按 `模板/任务单.md`）。
2. 派给 Codex（会在后台运行 `codex exec`，并点亮监工台的派单光流）：
   ```
   cd ~/Documents/TriBody-Agents && python3 -m tribody dispatch --exec codex --run --wait \
     --prompt-file /tmp/brief.md --workspace <项目文件夹绝对路径> \
     --verify-cmd "<任务单里的验收命令>" "<一句话摘要>"
   ```
3. 读回执：看 Codex 的输出和验收命令结果，状态变成 verified 才算完成；没过就改任务单再派一次。
4. 派大单前先看额度：`cd ~/Documents/TriBody-Agents && python3 -m tribody status`

## 请顾问（Opus）时
1. 先占一个关口名额：
   ```
   cd ~/Documents/TriBody-Agents && python3 -m tribody gate --event-id <唯一编号> --gate <visual_or_tone|major_plan_fork|rework_arbitration> --reason "<一句话>"
   ```
   用户说「这项很重要」或项目是毕设、MDUM 面试时，加 `--override`。
2. 按 `模板/顾问简报.md` 写简报（≤3KB），交给用户转给 Claude Opus；如果用户同意，也可以直接在 Antigravity 里切到 Claude Opus 5.5 发简报。

## 自动请顾问（Claude Opus，经 Claude Code）
关口名额用 `tribody gate` 占好之后，不用让用户转发，直接在终端运行：
```
cd ~/Documents/AI-Workflow && cat /tmp/advisor_brief.md | claude -p --model opus --max-turns 1 "你是三体工作流的顾问，按本文件夹 CLAUDE.md 的规则，只根据下面这份简报作答，500 字以内。"
```
- 简报必须 ≤3KB，先写到 /tmp/advisor_brief.md。
- 读取 Opus 的回复后照它的建议拆单；回复里列为「需要用户拍板」的事项，停下来问用户。
- 找不到 claude 命令时，先 `export PATH="$HOME/.local/bin:$PATH"`。

## 本项目规矩（作品集网站）
- 纯静态：HTML + CSS + 原生 JS，不用框架，不用 npm 构建
- 所有数字只从 data/facts.json 读；项目卡片只从 data/projects.json 生成
- data/raw/ 只读，不改不删；处理结果放 data/processed/
- 不复制 shekhrajpuri 仓库的代码、图片、文字
- 不加联系表单；页面不出现出生日期、国籍
- 图片 ≤300 KB，宽 1600 px；仓库总大小 <50 MB
- 不准 git push（由 Yiran 自己 push）
- 不放：公司 InSAR 数据、PhotonSkin 配方/专利/内部资料、屹星科技资料、他人经历、出生日期
