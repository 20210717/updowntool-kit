# UpDownTool Kit

中文说明在前，English below。

一个给 [teknixstuff 的 UpDownTool](https://teknixstuff.com/Libraries/Projects/UpDownTool/) 配套的**中文显示工具链**：把官方 Windows 10 LTSC 2021 镜像装进通用外壳、预集成最新累积更新、一键运行保留程序/文件/设置的升级安装。**所有命令与参数保持英文原版，只有给用户看的提示是中文**（`-Lang en` 可切英文）。

## 这个仓库里有什么 / 没有什么

| 仓库里有（本仓库代码，MIT） | 仓库里没有（运行时获取） |
|---|---|
| `tool.ps1` 主脚本 | 微软安装媒体文件（外壳） |
| `启动.cmd` 双击入口 | 作者改版的 `setupcompat.dll` |
| 双语文档 | 任何 WIM / ESD / MSU |

原因：含微软二进制的仓库会被下架。原作者也是这么做的——ISO 只挂在第三方文件托管，GitHub 只放自写代码。本仓库延续这个干净架构：**代码归你，材料走官方/原始来源**。

## 材料从哪来

1. **外壳 + 裁判补丁**：从原版 `UpDownTool_LTSC_v3.iso`（[作者项目页](https://teknixstuff.com/Libraries/Projects/UpDownTool/)）剥取——去掉 `sources\install.esd` 和 `sources\boot.wim`，其余整体复制到 `updowntool-shell\`。作者的 `setupcompat.dll` / `EI.CFG` / `downgrade.bat` 原封不动。
2. **系统底子**：官方 Windows 10 企业版 LTSC 2021 x64 ISO（VLSC/评估中心/订阅，零件号 X22-84402，zh-CN 单语言，19044.1288）。
3. **累积更新**：脚本自动从微软 Update Catalog 解析并下载（默认 KB5143583 = 19044.7943，2026-12-10 带外更新；可用 `-Kb` 换成当时最新）。

## 用法

双击 `启动.cmd`，中文菜单：

1. **查看当前状态** —— 校验外壳与作者改动哈希，显示镜像版本/版本标识/语言。
2. **组装镜像** —— 点选或拖入官方 LTSC ISO，自动校验（x64、19044/19041 线、EnterpriseS），复制进外壳。
3. **集成更新** —— 下载最新 LCU，提权 DISM 挂载→装补丁→`/Set-AllIntl:zh-CN` 钉死默认中文→`/ResetBase` 清理→提交。约 20–50 分钟，中文阶段提示。失败自动丢弃挂载，原镜像无损。
4. **运行升级安装** —— 中文警告+确认后，执行作者英文原版命令：
   `setup.exe /dynamicupdate disable /auto upgrade /bitlocker alwayssuspend /compat ignorewarning /DiagnosticPrompt enable /imageindex 1 /telemetry disable`

命令行等价：`powershell -File tool.ps1 -Action integrate -Kb KB5143583`（`-Action info|assemble|integrate|run`，`-Lang en`，`-Yes` 跳过确认）。

## 原理（一句话）

搬家的始终是微软自己的 `setup.exe`；作者的 `setupcompat.dll` 补丁只改"能不能降级"的裁决，与镜像版本无关。所以**外壳和补丁不动，把镜像换成"官方底子 + 预装最新补丁"**，装出来直接就是新版本，不用等作者更新。

## 注意

- 升级安装会替换当前系统（保留文件/程序/设置）。**先备份重要数据**。
- 镜像语言须与目标机系统 UI 语言一致（setup 升级的硬规则）。
- 集成需要管理员权限（UAC）；系统若有待重启项，建议先重启。
- 装出的 Enterprise LTSC 为 VL 通道，需 KMS/MAK 授权，本工具不处理激活。
- 仅支持 LTSC 2021（19044 线）；LTSC 2019/2015 跨代不支持。

## 致谢

裁判补丁与工具思路来自 [teknixstuff](https://teknixstuff.com/)（Revert8Plus 作者）。本仓库仅包含配套自写代码，不含其改版二进制。

## 许可

本仓库自写代码：MIT（见 LICENSE）。微软媒体文件与作者补丁各自遵循其原始条款，不在本仓库分发。

---

# UpDownTool Kit (English)

A **Chinese-UI toolchain** for [teknixstuff's UpDownTool](https://teknixstuff.com/Libraries/Projects/UpDownTool/): put an official Windows 10 LTSC 2021 image into a generic shell, slipstream the latest cumulative update, and run the keep-apps/files/settings upgrade install in one click. **All commands and parameters stay in their original English; only user-facing messages are Chinese** (`-Lang en` switches to English).

## What is / isn't in this repo

| In the repo (MIT code) | Not in the repo (fetched at runtime) |
|---|---|
| `tool.ps1` main script | Microsoft setup media (the shell) |
| `启动.cmd` double-click entry | The author's patched `setupcompat.dll` |
| Bilingual docs | Any WIM / ESD / MSU |

Repos containing Microsoft binaries get taken down. The original author does the same: ISOs on third-party file hosting, GitHub for self-written code only. This repo keeps that clean split: **code is yours, materials come from official/original sources**.

## Materials

1. **Shell + referee patch**: extract from the original `UpDownTool_LTSC_v3.iso` ([author's page](https://teknixstuff.com/Libraries/Projects/UpDownTool/)) — copy everything except `sources\install.esd` and `sources\boot.wim` into `updowntool-shell\`. Keep the author's `setupcompat.dll` / `EI.CFG` / `downgrade.bat` untouched.
2. **Base image**: official Windows 10 Enterprise LTSC 2021 x64 ISO (VLSC/Eval/subscription, part X22-84402, zh-CN single language, 19044.1288).
3. **Cumulative update**: the script resolves and downloads it from Microsoft Update Catalog (default KB5143583 = 19044.7943, the 2026-12-10 out-of-band update; pass `-Kb` for the latest one).

## Usage

Double-click `启动.cmd` for the Chinese menu:

1. **Status** — verify shell and author-modification hashes; show image version/edition/languages.
2. **Assemble** — pick/drop an official LTSC ISO; auto-validate (x64, 19044/19041 line, EnterpriseS); copy into the shell.
3. **Integrate** — download the latest LCU, then elevated DISM: mount → add package → `/Set-AllIntl:zh-CN` (pin default Chinese) → `/ResetBase` cleanup → commit. ~20–50 min with Chinese stage messages. On failure the mount is discarded and the original image stays intact.
4. **Run upgrade install** — after a Chinese warning + confirmation, executes the author's original English command line (see above).

CLI equivalent: `powershell -File tool.ps1 -Action integrate -Kb KB5143583` (`-Action info|assemble|integrate|run`, `-Lang en`, `-Yes` to skip confirmations).

## How it works (one line)

Microsoft's own `setup.exe` does the migration; the author's `setupcompat.dll` patch only changes the "is downgrade allowed" verdict and is version-agnostic. So **keep the shell and patch, swap the image for "official base + slipstreamed latest update"** — the installed system is up to date without waiting for the author.

## Notes

- The upgrade replaces your current OS (keeping files/programs/settings). **Back up first.**
- Image language must match the target machine's UI language (setup upgrade rule).
- Integration needs admin (UAC); reboot first if a pending-reboot item exists.
- The installed Enterprise LTSC is VL-channel; activate via KMS/MAK — not handled here.
- LTSC 2021 (19044 line) only; LTSC 2019/2015 are cross-generation and unsupported.

## Credits

Referee patch and tool concept by [teknixstuff](https://teknixstuff.com/) (author of Revert8Plus). This repo ships only the companion self-written code, not his modified binaries.

## License

Self-written code: MIT (see LICENSE). Microsoft media and the author's patch follow their original terms and are not redistributed here.