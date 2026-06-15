# 一行 PowerShell 解决代理工具残留问题：开机自动关闭 Windows 代理

## 问题背景

很多开发者使用 TaiShan Net、Clash、V2Ray 等代理工具访问外网。但有一个常见痛点：**用完代理后直接关机，下次开机时 Windows 代理开关仍然是开启状态**，导致国内网站全部无法访问。每次开机都要手动去「设置 → 网络和 Internet → 代理」里关掉"使用代理服务器"，非常影响体验。

## 为什么会出现这个问题

代理工具（如 TaiShan Net）运行时，会修改系统代理配置，将流量指向本地代理端口（如 `127.0.0.1:7890`）。正常退出代理工具时，工具会自动恢复系统代理设置。但如果直接关机，工具没有机会执行清理逻辑，代理配置就被"残留"下来了。

具体来说，Windows 的代理配置存储在注册表中：

```
HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings
```

关键的两个键值：

| 键名 | 类型 | 作用 |
|------|------|------|
| `ProxyEnable` | DWORD | 代理开关：1=开启，0=关闭 |
| `ProxyServer` | STRING | 代理服务器地址，如 `127.0.0.1:7890` |

代理工具开启时，`ProxyEnable` 被设为 `1`，流量被导向本地代理端口。代理工具退出后如果端口已不可用，所有网络请求都会失败——这就是"能连 Wi-Fi 但上不了网"的根本原因。

## 解决方案

既然问题的根源是注册表键值没有恢复，那就写一个开机自动执行的脚本，强制把这两个键值改回来。核心代码只有两行：

```powershell
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -Name ProxyEnable -Value 0 -Type DWord
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" -Name ProxyServer -Value "" -Type String -ErrorAction SilentlyContinue
```

- 第一行将 `ProxyEnable` 设为 `0`，关闭代理开关
- 第二行将 `ProxyServer` 清空，防止残留的代理地址被其他程序读取

## 如何让脚本开机自动运行

### 方案对比

| 方案 | 优点 | 缺点 | 推荐场景 |
|------|------|------|----------|
| **计划任务** | 静默运行、最高权限、触发灵活 | 配置步骤稍多 | 推荐，适合所有场景 |
| **启动文件夹** | 极简、拖入即用 | 会闪现窗口、权限受限 | 快速验证 |
| **注册表 Run 键** | 不依赖任务计划程序 | 不够灵活、管理不便 | 不推荐 |
| **组策略** | 适合企业批量部署 | 仅专业版/企业版可用 | IT 管理员 |

### 计划任务配置（推荐）

用管理员权限创建，核心参数：

- **触发器**：`AtLogon`（用户登录时触发，比系统启动更合适，因为代理配置是用户级别的）
- **执行权限**：`Highest`（确保有权限修改注册表）
- **窗口模式**：`Hidden`（静默执行，无弹窗）

一键创建命令：

```powershell
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-WindowStyle Hidden -File `"C:\path\to\DisableProxy.ps1`""
$trigger = New-ScheduledTaskTrigger -AtLogon
Register-ScheduledTask -TaskName "DisableProxyOnStartup" -Action $action -Trigger $trigger -RunLevel Highest -Force
```

## 更进一步：为什么不用"退出前自动恢复"

你可能会想：能不能让代理工具在关机前自动清理？理论上可以，但不可靠：

1. Windows 关机时给进程的时间窗口很短（默认 5 秒），复杂清理逻辑大概率执行不完
2. 强制关机、蓝屏、断电等场景下完全没有执行机会
3. 不同代理工具的实现质量参差不齐

开机修复的策略更稳健：**不管上一次是怎么关机的，开机后保证系统处于干净状态**。

## 总结

两行 PowerShell + 一个开机计划任务，就解决了这个困扰已久的问题。整个方案的思路可以推广到其他类似的"系统状态残留"问题——与其依赖工具自身清理（不可控），不如在系统启动时主动重置到期望状态。

---

项目地址：[GitHub - disable-proxy-on-startup](https://github.com/your-username/disable-proxy-on-startup)

> 本文档位于项目仓库的 `article.md`，可直接作为技术博客发布。
