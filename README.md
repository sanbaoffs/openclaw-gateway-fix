1  # 🦞 OpenClaw 网关 Web 界面一键修复工具
2  
3  解决 OpenClaw 启动后 Web 控制台报 `unauthorized: token mismatch` 或端口冲突的自动化脚本（Windows）。
4  
5  ## 📌 问题现象
6  - 访问 `http://127.0.0.1:18789`（或其他端口）时提示 `gateway token missing / mismatch`
7  - 网关日志显示 `token_mismatch` 或 `address already in use`
8  - 配置文件缺失 `gateway.auth.token`，导致每次启动随机生成 token
9  - 多次启动后端口被占用，提示 `EADDRINUSE`
10 
11 ## 🛠️ 修复原理
12 脚本自动执行以下步骤：
13 1. **停止残留进程**：结束所有 `openclaw` 相关的 Node 进程
14 2. **释放端口**：强制结束占用目标端口的进程（默认 18789）
15 3. **禁用计划任务**：防止 Windows 计划任务自动重启旧实例
16 4. **备份并重建配置**：生成包含固定 token 的最小化 `openclaw.json`
17 5. **启动网关**：以固定 token 运行网关
18 6. **打开浏览器**：自动访问带 token 的 Dashboard URL
19 
20 ## 📦 快速开始（推荐：双击运行）
21 
22 > **前置条件**：请确保 OpenClaw 已正确安装，且 `openclaw` 命令可在命令行中直接执行（例如 `openclaw --version` 能正常输出）。
23 
24 ### 1. 下载本仓库所有文件
25 确保以下两个文件在同一目录：
26 - `Fix-OpenClaw.ps1` （核心修复脚本）
27 - `Run-Fix.bat` （双击运行的包装器）
28 
29 ### 2. 修改固定 token（重要）
30 用记事本打开 `Fix-OpenClaw.ps1`，找到第 8 行：
31 ```powershell
32 $FIXED_TOKEN = "MySecretToken2026"
33 ```
34 将 `MySecretToken2026` 替换为一个强密码，例如 `MyStrongToken123`。
35 
36 > 💡 提示：可以用 PowerShell 生成随机 GUID：`[guid]::NewGuid()`
37 
38 ### 3. 以管理员身份运行 `Run-Fix.bat`
39 - 右键 `Run-Fix.bat` → **以管理员身份运行**
40 - 脚本会自动执行修复，完成后浏览器会打开带 token 的控制界面
41 
42 ## 🖥️ 手动运行（备选）
43 如果批处理失败，可以手动执行 PowerShell 脚本：
44 1. 以管理员身份打开 PowerShell
45 2. 执行以下命令：
46    ```powershell
47    Set-ExecutionPolicy Bypass -Scope Process -Force
48    .\Fix-OpenClaw.ps1
49    ```
50 
51 ## ⚙️ 自定义配置
52 - **修改端口**：编辑 `Fix-OpenClaw.ps1` 第 7 行的 `$GATEWAY_PORT`（需与网关实际监听端口一致，可从日志中查找）
53 - **保留原有配置**：脚本会自动备份原 `openclaw.json` 为 `.bak` 文件，如需恢复可手动替换
54 
55 ## ⚠️ 注意事项
56 - 脚本会覆盖 `%USERPROFILE%\.openclaw\openclaw.json`，请确认没有重要自定义配置（已自动备份）
57 - 若您有复杂的自定义配置（如多 agent、插件设置），请手动合并而非直接运行脚本
58 - 仅适用于 **Windows** 系统，且已正确安装 OpenClaw 并加入 PATH
59 - 脚本中的 `openclaw gateway run` 会在前台启动网关，关闭终端会停止服务。如需后台运行，可修改脚本为 `Start-Process -WindowStyle Hidden`
60 - **管理员权限**：必须右键“以管理员身份运行” `.bat` 或 PowerShell，否则无法停止系统进程
61 - **执行策略**：`.bat` 内部已使用 `-ExecutionPolicy Bypass` 临时绕过限制，不会修改系统设置
62 
63 ## 🧩 可选：修复插件缺失模块
64 如果日志中仍有 `Cannot find module 'json5'` 错误，可在网关运行后执行：
65 ```powershell
66 cd ~\.openclaw\plugin-runtime-deps\openclaw-*\ 
67 npm install json5 chalk
68 openclaw gateway restart
69 ```
70 
71 ## 🤝 贡献
72 欢迎提交 Issue 或 PR 改进脚本。如果您有更好的修复思路，请与社区分享。
73 
74 ## 📄 许可证
75 MIT
76 
77 ---
78 
79 **愿您的 OpenClaw 永远连接顺畅，不再被 token 困扰！**