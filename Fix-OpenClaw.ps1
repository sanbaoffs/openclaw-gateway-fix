# SPDX-License-Identifier: MIT
# SPDX-FileCopyrightText: 2026 Sanbaoffs
<#
.SYNOPSIS
    修复 OpenClaw 网关 Web 界面 token/端口问题
.DESCRIPTION
    自动停止占用端口的进程，生成固定 token 配置文件，启动网关并打开带 token 的浏览器。
.NOTES
    作者: 基于实际故障排查经验整理
#>

# ---------- 配置区 ----------
$GATEWAY_PORT = 18789                     # 默认端口，按需修改
$FIXED_TOKEN = "MySecretToken2026"       # 请替换为您自己的强 token（例如 GUID）
$CONFIG_PATH = "$env:USERPROFILE\.openclaw\openclaw.json"
$BACKUP_PATH = "$CONFIG_PATH.bak"

# ---------- 0. 检查 openclaw 命令是否可用 ----------
Write-Host "检查 OpenClaw 命令..." -ForegroundColor Cyan
$openclawPath = (Get-Command openclaw -ErrorAction SilentlyContinue).Source
if (-not $openclawPath) {
    Write-Host "错误：未找到 openclaw 命令。请确保 OpenClaw 已正确安装并添加到 PATH。" -ForegroundColor Red
    Write-Host "您可以运行 'npm install -g openclaw' 来安装。" -ForegroundColor Yellow
    pause
    exit 1
}
Write-Host "找到 openclaw: $openclawPath" -ForegroundColor Green

# ---------- 1. 停止所有残留 OpenClaw 进程 ----------
Write-Host "正在停止残留的 OpenClaw 进程..." -ForegroundColor Cyan
$openclawProcesses = Get-Process -Name node -ErrorAction SilentlyContinue | Where-Object {
    $_.CommandLine -like "*openclaw*"
}
foreach ($proc in $openclawProcesses) {
    try {
        Stop-Process -Id $proc.Id -Force -ErrorAction Stop
        Write-Host "已停止进程 PID: $($proc.Id)" -ForegroundColor Green
    } catch {
        Write-Warning "无法停止进程 PID $($proc.Id): $_"
    }
}

# ---------- 2. 释放指定端口 ----------
Write-Host "正在检查端口 $GATEWAY_PORT 占用情况..." -ForegroundColor Cyan
$portProcess = netstat -ano | Select-String ":$GATEWAY_PORT " | Select-String "LISTENING"
if ($portProcess) {
    $pidMatch = [regex]::Match($portProcess, '\s+(\d+)\s*$')
    if ($pidMatch.Success) {
        $pid = $pidMatch.Groups[1].Value
        Write-Host "结束占用端口的进程 PID: $pid" -ForegroundColor Yellow
        taskkill /PID $pid /F 2>&1 | Out-Null
        Start-Sleep -Seconds 1
    }
}

# ---------- 3. 禁用可能自动重启的计划任务 ----------
Write-Host "禁用 OpenClaw 计划任务（避免自动重启）..." -ForegroundColor Cyan
schtasks /End /TN "OpenClaw Gateway" 2>$null
schtasks /Change /TN "OpenClaw Gateway" /Disable 2>$null

# ---------- 4. 备份并生成新配置文件（固定 token） ----------
if (Test-Path $CONFIG_PATH) {
    Copy-Item $CONFIG_PATH $BACKUP_PATH -Force
    Write-Host "已备份原配置文件到: $BACKUP_PATH" -ForegroundColor Green
}

Write-Host "生成新的配置文件（固定 token）..." -ForegroundColor Cyan
$configJson = @"
{
  "gateway": {
    "mode": "local",
    "port": $GATEWAY_PORT,
    "auth": {
      "token": "$FIXED_TOKEN"
    }
  },
  "agents": {
    "defaults": {
      "workspace": "$env:USERPROFILE\\.openclaw\\workspace"
    }
  },
  "meta": {
    "lastTouchedVersion": "2026.4.27",
    "lastTouchedAt": "$(Get-Date -Format 'yyyy-MM-ddTHH:mm:ss.fffZ')"
  }
}
"@

# 确保 .openclaw 目录存在
if (-not (Test-Path "$env:USERPROFILE\.openclaw")) {
    New-Item -Path "$env:USERPROFILE\.openclaw" -ItemType Directory -Force | Out-Null
}
$configJson | Set-Content -Path $CONFIG_PATH -Encoding utf8 -Force
Write-Host "配置文件已写入: $CONFIG_PATH" -ForegroundColor Green

Write-Warning "请确保已将脚本中的 `$FIXED_TOKEN` 替换为您自己的强 token（例如 `[guid]::NewGuid()`）。当前 token = $FIXED_TOKEN"

# ---------- 5. 启动网关（后台运行） ----------
Write-Host "正在启动 OpenClaw 网关..." -ForegroundColor Cyan
# 通过 cmd /c 启动，避免 Start-Process 直接调用脚本失败
Start-Process -FilePath "cmd.exe" -ArgumentList '/c start /b openclaw gateway run'

# ---------- 6. 等待网关端口就绪（轮询代替固定 Sleep） ----------
Write-Host "等待网关端口 $GATEWAY_PORT 就绪..." -ForegroundColor Cyan
$timeout = 30  # 最长等待 30 秒
$startTime = Get-Date
while (-not (Test-NetConnection -ComputerName 127.0.0.1 -Port $GATEWAY_PORT -InformationLevel Quiet -ErrorAction SilentlyContinue)) {
    Start-Sleep -Milliseconds 500
    if ((Get-Date) - $startTime -gt [TimeSpan]::FromSeconds($timeout)) {
        Write-Host "超时：网关未能在 $timeout 秒内启动。" -ForegroundColor Red
        Write-Host "请检查 OpenClaw 安装或手动运行 'openclaw gateway run' 查看错误。" -ForegroundColor Yellow
        pause
        exit 1
    }
}
Write-Host "网关端口已就绪。" -ForegroundColor Green

# ---------- 7. 打开带 token 的浏览器 ----------
$dashboardUrl = "http://127.0.0.1:$GATEWAY_PORT/?token=$FIXED_TOKEN"
Write-Host "正在打开浏览器: $dashboardUrl" -ForegroundColor Cyan
Start-Process $dashboardUrl

Write-Host "修复完成！若浏览器未自动打开，请手动访问此 URL。" -ForegroundColor Green