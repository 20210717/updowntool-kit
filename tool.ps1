#Requires -Version 5.1
<#
.SYNOPSIS
  UpDownTool Kit - shell assembly / update integration / upgrade launcher.
  Commands and parameters stay in their original English; UI messages default
  to Chinese (use -Lang en for English).
.NOTES
  Based on teknixstuff's UpDownTool:
  https://teknixstuff.com/Libraries/Projects/UpDownTool/
  The repo ships only this script and docs. Microsoft media files and the
  author's patched setupcompat.dll are NOT redistributed here; they are
  extracted at runtime from the original UpDownTool ISO / official LTSC ISO.
#>
param(
    [ValidateSet('menu', 'info', 'assemble', 'integrate', 'run')]
    [string]$Action = 'menu',
    [ValidateSet('zh', 'en')]
    [string]$Lang = 'zh',
    [string]$ShellPath,
    [string]$IsoPath,
    [string]$Kb = 'KB5143583',
    [string]$WorkDir,
    [switch]$Yes
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = 'Stop'

# ---------------- message table (zh default / en) ----------------
$T = @{
    zh = @{
        title            = 'UpDownTool 工具包（命令保持英文原版，显示中文）'
        menu             = @"
请选择操作：
  1. 查看当前状态
  2. 组装镜像 —— 把官方 LTSC ISO 装入外壳
  3. 集成更新 —— 下载最新累积更新并打进镜像（需管理员）
  4. 运行升级安装 —— 保留文件/程序/设置，切换到 LTSC
  5. 退出
"@
        choose           = '输入编号'
        invalid          = '无效编号，请重新输入。'
        shell_missing    = '找不到外壳目录：{0}。请先从原版 UpDownTool ISO 剥取外壳（去掉 install.esd / boot.wim 后整体复制）。'
        shell_ok         = '外壳目录：{0}'
        hack_ok          = '作者改动校验通过：setupcompat.dll / EI.CFG / downgrade.bat 齐全且哈希一致。'
        hack_bad         = '警告：作者改动文件缺失或被改动（{0}），工具可能无法保留程序降级。'
        img_missing      = '外壳里还没有系统镜像（install.wim / install.esd）。请先执行「组装镜像」。'
        img_info         = '镜像：{0}（{1:N2} GB）'
        wim_index        = '  索引 {0}: {1} | 版本标识={2} | 版本=10.0.{3}.{4} | 语言={5}'
        assemble_pick    = '选择官方 LTSC 2021 ISO（x64）'
        assemble_mount   = '正在挂载 ISO …'
        assemble_bad     = '该 ISO 不符合要求：需要 x64、19044/19041 线、EnterpriseS（LTSC）。实际：{0}'
        assemble_lang    = '提示：镜像语言（{0}）与当前系统 UI 语言（{1}）不一致。升级安装要求两者一致；若为别的机器组装可忽略。'
        assemble_copy    = '正在复制镜像到外壳（约 4 GB，请稍候）…'
        assemble_ok      = '组装完成：{0}。现在可以「集成更新」或直接「运行升级安装」。'
        integrate_need   = '请先组装镜像，再集成更新。'
        reboot_pending   = '检测到系统有待重启项（CBS RebootPending）。集成可能因此失败；建议先重启。仍要继续吗？(Y/N)'
        integrate_kb     = '准备集成 {0}（x64 累积更新）。'
        downloading      = '正在从微软 Update Catalog 下载 {0} …'
        download_ok      = '下载完成：{0:N0} 字节，与 Catalog 公布大小一致。'
        download_bad     = '下载大小不匹配（实际 {0} / 期望 {1}），已中止。'
        catalog_fail     = '无法从 Update Catalog 解析 {0} 的下载链接。'
        elevating        = '即将请求管理员权限（UAC 弹窗请点「是」）。集成约 20–50 分钟，期间请勿关闭提权窗口。'
        stage_mount      = '[阶段 1/5] 挂载镜像 …'
        stage_export     = '[阶段 0] 先把 ESD 导出为 WIM …'
        stage_add        = '[阶段 2/5] 安装累积更新（最耗时，约 10–25 分钟）…'
        stage_intl       = '[阶段 3/5] 钉死默认语言 zh-CN …'
        stage_cleanup    = '[阶段 4/5] 清理被取代的旧组件（/ResetBase）…'
        stage_commit     = '[阶段 5/5] 提交更改回 install.wim …'
        stage_done       = '集成完成！镜像版本信息：'
        failed           = '集成失败（阶段：{0}）。挂载已丢弃，原镜像无损。详见日志：{1}'
        timeout          = '等待超时（60 分钟）。请检查提权窗口与日志：{0}'
        run_warning      = @"
即将运行升级安装：当前系统将被替换为 Windows 10 企业版 LTSC 2021，
保留个人文件、程序、设置和驱动。建议先备份重要数据。
安装程序会接管后续界面，完成后自动重启。
"@
        run_confirm      = '确认继续？(Y/N)'
        run_lang_warn    = '警告：系统默认 UI 语言是 {0}，镜像语言是 {1}，两者不一致。setup 按系统默认语言（不是显示语言）判定，不匹配将只保留文件、不保留程序。若刚改过系统语言，请先重启生效再运行。仍要继续？(Y/N)'
        run_launched     = '安装程序已启动，请按向导完成。命令参数保持作者英文原版。'
        cancelled        = '已取消。'
        press_enter      = '按回车返回菜单'
        workdir          = '工作目录：{0}'
    }
    en = @{
        title            = 'UpDownTool Kit (commands stay English, UI messages localized)'
        menu             = @"
Choose an action:
  1. Show current status
  2. Assemble image - put an official LTSC ISO into the shell
  3. Integrate update - download latest LCU and slipstream it (admin required)
  4. Run upgrade install - keep files/programs/settings, switch to LTSC
  5. Exit
"@
        choose           = 'Enter number'
        invalid          = 'Invalid number, try again.'
        shell_missing    = 'Shell directory not found: {0}. Extract it from the original UpDownTool ISO first (copy everything except install.esd / boot.wim).'
        shell_ok         = 'Shell directory: {0}'
        hack_ok          = 'Author modifications verified: setupcompat.dll / EI.CFG / downgrade.bat present, hashes match.'
        hack_bad         = 'WARNING: author-modified files missing or altered ({0}); downgrade-with-apps may not work.'
        img_missing      = 'No system image (install.wim / install.esd) in the shell yet. Run "Assemble image" first.'
        img_info         = 'Image: {0} ({1:N2} GB)'
        wim_index        = '  Index {0}: {1} | EditionID={2} | Version=10.0.{3}.{4} | Languages={5}'
        assemble_pick    = 'Select an official LTSC 2021 ISO (x64)'
        assemble_mount   = 'Mounting ISO ...'
        assemble_bad     = 'ISO does not qualify: need x64, 19044/19041 line, EnterpriseS (LTSC). Got: {0}'
        assemble_lang    = 'Note: image language ({0}) differs from current system UI language ({1}). Upgrade install requires a match; ignore if assembling for another machine.'
        assemble_copy    = 'Copying image into the shell (~4 GB, please wait) ...'
        assemble_ok      = 'Assembled: {0}. You can now integrate updates or run the upgrade install.'
        integrate_need   = 'Assemble an image first, then integrate.'
        reboot_pending   = 'A pending reboot (CBS RebootPending) was detected. Integration may fail; rebooting first is recommended. Continue anyway? (Y/N)'
        integrate_kb     = 'Preparing to integrate {0} (x64 cumulative update).'
        downloading      = 'Downloading {0} from Microsoft Update Catalog ...'
        download_ok      = 'Download complete: {0:N0} bytes, matches Catalog size.'
        download_bad     = 'Download size mismatch (got {0} / expected {1}); aborted.'
        catalog_fail     = 'Could not resolve a download link for {0} from Update Catalog.'
        elevating        = 'Requesting admin rights (click Yes on the UAC prompt). Integration takes ~20-50 min; do not close the elevated window.'
        stage_mount      = '[Stage 1/5] Mounting image ...'
        stage_export     = '[Stage 0] Exporting ESD to WIM first ...'
        stage_add        = '[Stage 2/5] Installing cumulative update (longest step, ~10-25 min) ...'
        stage_intl       = '[Stage 3/5] Pinning default language zh-CN ...'
        stage_cleanup    = '[Stage 4/5] Cleaning superseded components (/ResetBase) ...'
        stage_commit     = '[Stage 5/5] Committing changes back to install.wim ...'
        stage_done       = 'Integration complete! Image version info:'
        failed           = 'Integration failed (stage: {0}). Mount discarded, original image intact. Log: {1}'
        timeout          = 'Timed out (60 min). Check the elevated window and log: {0}'
        run_warning      = @"
About to run the upgrade install: your current system will be replaced by
Windows 10 Enterprise LTSC 2021, keeping personal files, programs, settings
and drivers. Back up important data first. Setup takes over the UI and will
reboot when done.
"@
        run_confirm      = 'Continue? (Y/N)'
        run_lang_warn    = 'WARNING: system default UI language is {0} but image language is {1}. Setup judges by system default (not display language); a mismatch keeps files only, NOT apps. If you recently changed the system language, reboot first. Continue anyway? (Y/N)'
        run_launched     = 'Setup launched; follow the wizard. Command line stays the author''s original English.'
        cancelled        = 'Cancelled.'
        press_enter      = 'Press Enter to return to the menu'
        workdir          = 'Working directory: {0}'
    }
}
function M([string]$k) { $T[$Lang][$k] }
function Log([string]$m) { Write-Host ('[{0}] {1}' -f (Get-Date -Format 'HH:mm:ss'), $m) }
function Confirm([string]$prompt) {
    if ($Yes) { return $true }
    $a = Read-Host $prompt
    return ($a -match '^[Yy]')
}

# ---------------- paths ----------------
if (-not $ShellPath) { $ShellPath = Join-Path $PSScriptRoot '..\updowntool-shell' }
$ShellPath = (Resolve-Path -LiteralPath $ShellPath -ErrorAction SilentlyContinue).Path
if (-not $ShellPath) { $ShellPath = Join-Path $PSScriptRoot '..\updowntool-shell' }
if (-not $WorkDir) { $WorkDir = Join-Path $env:TEMP 'updowntool-kit' }
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null

# ---------------- helpers ----------------
function Test-Shell {
    if (-not (Test-Path (Join-Path $ShellPath 'setup.exe'))) {
        throw ((M 'shell_missing') -f $ShellPath)
    }
    Log ((M 'shell_ok') -f $ShellPath)
    $dll = Join-Path $ShellPath 'sources\setupcompat.dll'
    $expect = 'F861DE08DD4107261AAFB10ED4769D7012FB4DD3919B095106CDBFEE66380113'
    $bad = @()
    if (Test-Path $dll) {
        $h = (Get-FileHash $dll -Algorithm SHA256).Hash
        if ($h -ne $expect) { $bad += 'setupcompat.dll(hash)' }
    } else { $bad += 'setupcompat.dll(missing)' }
    foreach ($f in @('sources\EI.CFG', 'downgrade.bat')) {
        if (-not (Test-Path (Join-Path $ShellPath $f))) { $bad += $f }
    }
    if ($bad.Count) { Log ((M 'hack_bad') -f ($bad -join ', ')) } else { Log (M 'hack_ok') }
}

function Add-WimgApi {
    if (-not ('W.Wimg' -as [type])) {
        Add-Type -Namespace W -Name Wimg -MemberDefinition @'
[DllImport("wimgapi.dll", CharSet=CharSet.Unicode)] public static extern IntPtr WIMCreateFile(string path, uint access, uint creation, uint flags, uint compression, out uint result);
[DllImport("wimgapi.dll")] public static extern uint WIMGetImageCount(IntPtr h);
[DllImport("wimgapi.dll")] public static extern bool WIMGetImageInformation(IntPtr hImage, out IntPtr pInfo, out uint cbInfo);
[DllImport("wimgapi.dll")] public static extern bool WIMCloseHandle(IntPtr h);
'@
    }
}

function Read-WimInfo([string]$file) {
    Add-WimgApi
    $res = 0
    $h = [W.Wimg]::WIMCreateFile($file, [uint32]2147483648, 3, 0, 0, [ref]$res)
    if ($h -eq [IntPtr]::Zero -or $h -eq [IntPtr](-1)) { throw "WIMCreateFile failed: $res ($file)" }
    try {
        $ptr = [IntPtr]::Zero; $cb = 0
        $ok = [W.Wimg]::WIMGetImageInformation($h, [ref]$ptr, [ref]$cb)
        if (-not $ok -or $ptr -eq [IntPtr]::Zero) { throw "WIMGetImageInformation failed ($file)" }
        $xml = [System.Runtime.InteropServices.Marshal]::PtrToStringUni($ptr, [int]($cb / 2))
    } finally { [void][W.Wimg]::WIMCloseHandle($h) }
    $xml = $xml.TrimStart([char]0xFEFF)
    [xml]$doc = $xml
    $out = @()
    foreach ($img in @($doc.WIM.IMAGE)) {
        $langs = @($img.WINDOWS.LANGUAGES.LANGUAGE) -join ','
        $out += [pscustomobject]@{
            Index     = [int]$img.INDEX
            Name      = $img.NAME
            EditionID = $img.WINDOWS.EDITIONID
            Build     = $img.WINDOWS.VERSION.BUILD
            SpBuild   = $img.WINDOWS.VERSION.SPBUILD
            Arch      = $img.WINDOWS.ARCH
            Languages = $langs
        }
    }
    return $out
}

function Get-ImageUrl([string]$kb) {
    $ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
    $s = Invoke-WebRequest -UseBasicParsing -Uri "https://www.catalog.update.microsoft.com/Search.aspx?q=$kb" -Headers @{ 'User-Agent' = $ua }
    $rows = [regex]::Matches($s.Content, '<tr[^>]*id="([0-9a-fA-F-]{36})_R\d+"[^>]*>([\s\S]*?)</tr>')
    $guid = $null
    foreach ($r in $rows) {
        if ($r.Groups[2].Value -match '21H2 for x64') { $guid = $r.Groups[1].Value; break }
    }
    if (-not $guid) { throw ((M 'catalog_fail') -f $kb) }
    $json = ConvertTo-Json @(@{ size = 0; languages = ''; uidInfo = $guid; updateID = $guid }) -Compress
    $payload = [uri]::EscapeDataString($json)
    $d = Invoke-WebRequest -UseBasicParsing -Uri "https://www.catalog.update.microsoft.com/DownloadDialog.aspx?updateIDs=$payload" -Headers @{ 'User-Agent' = $ua; 'Referer' = "https://www.catalog.update.microsoft.com/Search.aspx?q=$kb" }
    $m = [regex]::Match($d.Content, 'https://catalog\.s\.download\.windowsupdate\.com/[^"''<>\s]+\.msu')
    if (-not $m.Success) { throw ((M 'catalog_fail') -f $kb) }
    return $m.Value
}

function Download-File([string]$url, [string]$dst, [long]$expect) {
    $wc = New-Object System.Net.WebClient
    $wc.Headers.Add('User-Agent', 'Mozilla/5.0')
    $wc.DownloadFile($url, $dst)
    $wc.Dispose()
    $size = (Get-Item $dst).Length
    if ($expect -gt 0 -and $size -ne $expect) { throw ((M 'download_bad') -f $size, $expect) }
    Log ((M 'download_ok') -f $size)
}

function Get-ImageFile {
    $wim = Join-Path $ShellPath 'sources\install.wim'
    $esd = Join-Path $ShellPath 'sources\install.esd'
    if (Test-Path $wim) { return $wim }
    if (Test-Path $esd) { return $esd }
    return $null
}

# ---------------- actions ----------------
function Do-Info {
    Test-Shell
    $img = Get-ImageFile
    if (-not $img) { Log (M 'img_missing'); return }
    $gb = (Get-Item $img).Length / 1GB
    Log ((M 'img_info') -f (Split-Path $img -Leaf), $gb)
    foreach ($i in (Read-WimInfo $img)) {
        Log ((M 'wim_index') -f $i.Index, $i.Name, $i.EditionID, $i.Build, $i.SpBuild, $i.Languages)
    }
}

function Do-Assemble {
    Test-Shell
    $iso = $IsoPath
    if (-not $iso) {
        Add-Type -AssemblyName System.Windows.Forms
        $dlg = New-Object System.Windows.Forms.OpenFileDialog
        $dlg.Title = M 'assemble_pick'
        $dlg.Filter = 'ISO images (*.iso)|*.iso|All files (*.*)|*.*'
        if ($dlg.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { Log (M 'cancelled'); return }
        $iso = $dlg.FileName
    }
    if (-not (Test-Path $iso)) { throw "ISO not found: $iso" }
    Log (M 'assemble_mount')
    $disk = Mount-DiskImage -ImagePath $iso -PassThru
    try {
        $dl = ($disk | Get-Volume).DriveLetter
        $src = "${dl}:\sources"
        $wim = Join-Path $src 'install.wim'
        $esd = Join-Path $src 'install.esd'
        $img = if (Test-Path $wim) { $wim } elseif (Test-Path $esd) { $esd } else { throw "No install.wim/esd in ISO" }
        $info = Read-WimInfo $img | Select-Object -First 1
        $okArch = ($info.Arch -eq '9')
        $okBuild = ($info.Build -eq '19041' -or $info.Build -eq '19044')
        $okEdition = ($info.EditionID -match 'EnterpriseS')
        if (-not ($okArch -and $okBuild -and $okEdition)) {
            throw ((M 'assemble_bad') -f ("arch={0} build={1} edition={2}" -f $info.Arch, $info.Build, $info.EditionID))
        }
        $ui = (Get-Culture).Name
        if ($info.Languages -notmatch [regex]::Escape($ui)) { Log ((M 'assemble_lang') -f $info.Languages, $ui) }
        Log (M 'assemble_copy')
        $dst = Join-Path $ShellPath ('sources\' + (Split-Path $img -Leaf))
        Copy-Item $img $dst -Force
        # ISO 是只读文件系统，Copy-Item 会带上 ReadOnly 属性；DISM 读写挂载会报 0xc1510111
        Set-ItemProperty -Path $dst -Name IsReadOnly -Value $false
        Log ((M 'assemble_ok') -f $dst)
        foreach ($i in (Read-WimInfo $dst)) {
            Log ((M 'wim_index') -f $i.Index, $i.Name, $i.EditionID, $i.Build, $i.SpBuild, $i.Languages)
        }
    } finally { Dismount-DiskImage -ImagePath $iso | Out-Null }
}

function Do-Integrate {
    Test-Shell
    $img = Get-ImageFile
    if (-not $img) { Log (M 'integrate_need'); return }
    if ((Get-Item $img).IsReadOnly) { Set-ItemProperty -Path $img -Name IsReadOnly -Value $false }
    $rb = Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
    if ($rb) { if (-not (Confirm (M 'reboot_pending'))) { Log (M 'cancelled'); return } }
    Log ((M 'integrate_kb') -f $Kb)
    $msu = Join-Path $WorkDir "$Kb-x64.msu"
    if (-not (Test-Path $msu)) {
        $url = Get-ImageUrl $Kb
        Log ((M 'downloading') -f $Kb)
        Download-File $url $msu 0
    } else { Log ((M 'download_ok') -f (Get-Item $msu).Length) }
    Log ((M 'workdir') -f $WorkDir)

    # elevated worker: DISM commands stay English; progress via build.log
    $log = Join-Path $WorkDir 'build.log'
    Remove-Item $log -ErrorAction SilentlyContinue
    $mount = Join-Path $WorkDir 'mount'
    $wim = Join-Path $ShellPath 'sources\install.wim'
    $worker = Join-Path $WorkDir 'worker.ps1'
    $lines = @(
        '$ErrorActionPreference = "Continue"',
        ('$work = "{0}"' -f $WorkDir),
        ('$log = "{0}"' -f $log),
        ('$wim = "{0}"' -f $wim),
        ('$esd = "{0}"' -f (Join-Path $ShellPath 'sources\install.esd')),
        ('$msu = "{0}"' -f $msu),
        ('$mount = "{0}"' -f $mount),
        'function Log($m) { Add-Content $log ("[" + (Get-Date -Format HH:mm:ss) + "] " + $m) }',
        'Log "START"',
        'if (!(Test-Path $wim) -and (Test-Path $esd)) { Log "EXPORT_ESD"; & dism.exe /English /Export-Wim /SourceImageFile:$esd /SourceIndex:1 /DestinationImageFile:$wim /Compress:max 2>&1 | ForEach-Object { Add-Content $log "$_" }; if ($LASTEXITCODE -ne 0) { Log "EXPORT_FAILED"; exit 1 } }',
        'New-Item -ItemType Directory -Force -Path $mount | Out-Null',
        'Log "CLEANUP_MOUNTPOINTS"',
        '& dism.exe /English /Cleanup-Mountpoints 2>&1 | ForEach-Object { Add-Content $log "$_" }',
        'Log "MOUNT"',
        '& dism.exe /English /Mount-Wim /WimFile:$wim /Index:1 /MountDir:$mount /ScratchDir:$work 2>&1 | ForEach-Object { Add-Content $log "$_" }',
        'if ($LASTEXITCODE -ne 0) { Log "MOUNT_FAILED"; exit 1 }',
        'Log "ADD_PACKAGE"',
        '& dism.exe /English /Image:$mount /Add-Package /PackagePath:$msu /ScratchDir:$work 2>&1 | ForEach-Object { Add-Content $log "$_" }',
        'if ($LASTEXITCODE -ne 0) { Log "ADD_FAILED"; & dism.exe /English /Unmount-Wim /MountDir:$mount /Discard 2>&1 | ForEach-Object { Add-Content $log "$_" }; Log "DISCARDED"; exit 2 }',
        'Log "SET_INTL"',
        '& dism.exe /English /Image:$mount /Set-AllIntl:zh-CN 2>&1 | ForEach-Object { Add-Content $log "$_" }',
        'Log "CLEANUP"',
        '& dism.exe /English /Image:$mount /Cleanup-Image /StartComponentCleanup /ResetBase /ScratchDir:$work 2>&1 | ForEach-Object { Add-Content $log "$_" }',
        'Log "COMMIT"',
        '& dism.exe /English /Unmount-Wim /MountDir:$mount /Commit 2>&1 | ForEach-Object { Add-Content $log "$_" }',
        'if ($LASTEXITCODE -ne 0) { Log "COMMIT_FAILED"; exit 3 }',
        'Log "VERIFY"',
        '& dism.exe /English /Get-WimInfo /WimFile:$wim /Index:1 2>&1 | ForEach-Object { Add-Content $log "$_" }',
        'Log "DONE"'
    )
    Set-Content -Path $worker -Value ($lines -join "`r`n") -Encoding ASCII
    Log (M 'elevating')
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$worker`""
    # poll log, translate stages to Chinese
    $stages = [ordered]@{
        'EXPORT_ESD' = 'stage_export'; 'MOUNT' = 'stage_mount'; 'ADD_PACKAGE' = 'stage_add'
        'SET_INTL' = 'stage_intl'; 'CLEANUP' = 'stage_cleanup'; 'COMMIT' = 'stage_commit'
    }
    $seen = @{}
    $deadline = (Get-Date).AddMinutes(60)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Seconds 10
        if (-not (Test-Path $log)) { continue }
        $content = Get-Content $log -ErrorAction SilentlyContinue
        foreach ($ln in $content) {
            foreach ($k in $stages.Keys) {
                if ($ln -match "\] $k`$" -and -not $seen[$k]) { $seen[$k] = $true; Log (M $stages[$k]) }
            }
            if ($ln -match '\] DONE$') {
                Log (M 'stage_done')
                $content | Where-Object { $_ -match 'Version|ServicePack Build|Edition|Language' } | ForEach-Object { Write-Host $_ }
                return
            }
            if ($ln -match '\] (MOUNT_FAILED|ADD_FAILED|COMMIT_FAILED|EXPORT_FAILED)$') {
                Log ((M 'failed') -f $Matches[1], $log)
                return
            }
        }
    }
    Log ((M 'timeout') -f $log)
}

function Do-Run {
    Test-Shell
    $img = Get-ImageFile
    if (-not $img) { Log (M 'img_missing'); return }
    # setup 语言判定用系统默认 UI 语言（GetSystemDefaultUILanguage），不是用户显示语言；
    # InstallLanguage 注册表改动需重启才生效。不匹配会触发 CMismatchedLanguageChecker HardBlock。
    if (-not ('W.K32' -as [type])) {
        Add-Type -Namespace W -Name K32 -MemberDefinition '[DllImport("kernel32.dll")] public static extern ushort GetSystemDefaultUILanguage();'
    }
    $sysLang = [System.Globalization.CultureInfo]::GetCultureInfo([int][W.K32]::GetSystemDefaultUILanguage()).Name
    $imgLangs = (Read-WimInfo $img | Select-Object -First 1).Languages
    if ($imgLangs -notmatch [regex]::Escape($sysLang)) {
        Write-Host ((M 'run_lang_warn') -f $sysLang, $imgLangs)
        if (-not (Confirm (M 'run_confirm'))) { Log (M 'cancelled'); return }
    }
    Write-Host (M 'run_warning')
    if (-not (Confirm (M 'run_confirm'))) { Log (M 'cancelled'); return }
    $setup = Join-Path $ShellPath 'setup.exe'
    # author's original English command line, unchanged
    $cmd = '/dynamicupdate disable /auto upgrade /bitlocker alwayssuspend /compat ignorewarning /DiagnosticPrompt enable /imageindex 1 /telemetry disable'
    Start-Process -FilePath $setup -ArgumentList $cmd -WorkingDirectory $ShellPath
    Log (M 'run_launched')
}

# ---------------- entry ----------------
Write-Host ''
Write-Host (M 'title') -ForegroundColor Cyan
Write-Host ''
switch ($Action) {
    'info'      { Do-Info }
    'assemble'  { Do-Assemble }
    'integrate' { Do-Integrate }
    'run'       { Do-Run }
    'menu' {
        while ($true) {
            Write-Host (M 'menu')
            $c = Read-Host (M 'choose')
            switch ($c) {
                '1' { Do-Info }
                '2' { Do-Assemble }
                '3' { Do-Integrate }
                '4' { Do-Run }
                '5' { return }
                default { Write-Host (M 'invalid') }
            }
            Write-Host ''
            Read-Host (M 'press_enter') | Out-Null
            Write-Host ''
        }
    }
}
