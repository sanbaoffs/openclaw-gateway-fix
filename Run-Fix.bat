@echo off
title OpenClaw 网关一键修复工具
REM SPDX-License-Identifier: MIT
REM SPDX-FileCopyrightText: 2026 Sanbaoffs

echo ========================================
echo   OpenClaw 网关 Web 界面一键修复
echo ========================================
echo.

:: 检查管理员权限
echo 正在检查管理员权限...
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [错误] 本工具需要管理员权限才能修复端口和进程。
    echo 请右键选择“以管理员身份运行”此文件。
    pause
    exit /b 1
)
echo [通过] 管理员权限已获取。
echo.

:: 检查 Fix-OpenClaw.ps1 是否存在
set "SCRIPT_DIR=%~dp0"
set "PS_SCRIPT=%SCRIPT_DIR%Fix-OpenClaw.ps1"
if not exist "%PS_SCRIPT%" (
    echo [错误] 未找到核心脚本 Fix-OpenClaw.ps1。
    echo 请确保该文件与 Run-Fix.bat 放在同一目录下。
    pause
    exit /b 1
)
echo [通过] 找到修复脚本: %PS_SCRIPT%
echo.

:: 启动修复脚本（临时绕过执行策略）
echo 正在启动修复脚本，请稍候...
PowerShell -NoProfile -ExecutionPolicy Bypass -File "%PS_SCRIPT%"

:: 检查 PowerShell 执行结果
if %errorlevel% neq 0 (
    echo.
    echo [警告] 修复脚本执行可能遇到问题，请查看上方的错误信息。
) else (
    echo.
    echo [完成] 修复脚本执行完毕。
)

echo.
echo 如果浏览器未自动打开，请手动访问以下地址：
echo http://127.0.0.1:18789/?token=你的token
echo.
pause