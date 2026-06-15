# Disable Proxy on Startup

每次开机自动关闭 Windows 代理服务器，解决因 VPN/代理工具（如 TaiShan Net）未正常退出导致无法上网的问题。

## 适用场景

- 使用代理工具后直接关机，下次开机代理开关仍为开启状态
- 开机后需要手动到「设置 → 网络和 Internet → 代理」中关闭"使用代理服务器"
- 希望自动化这一操作，开机即自动关闭代理

## 原理

通过修改注册表项关闭代理：

```
HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings
  ProxyEnable = 0    # 关闭代理开关
  ProxyServer = ""   # 清空代理服务器地址
```

## 安装方法

### 方式一：一键安装（推荐）

右键 `install.ps1` → **使用 PowerShell 运行（以管理员身份）**，脚本会自动：

1. 检查管理员权限
2. 创建名为 `DisableProxyOnStartup` 的计划任务
3. 立即执行一次验证代理是否已关闭

全程无需手动配置。

### 方式二：手动创建计划任务

1. 打开「任务计划程序」（Win+R 输入 `taskschd.msc`）
2. 点击右侧「创建任务」
3. **常规**选项卡：名称 `DisableProxyOnStartup`，勾选「使用最高权限运行」
4. **触发器** → 新建：开始任务选「登录时」
5. **操作** → 新建：程序 `powershell.exe`，参数 `-WindowStyle Hidden -File "路径\DisableProxy.ps1"`

### 方式三：命令行创建

以管理员身份运行 PowerShell：

```powershell
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-WindowStyle Hidden -File `"C:\path\to\DisableProxy.ps1`""
$trigger = New-ScheduledTaskTrigger -AtLogon
Register-ScheduledTask -TaskName "DisableProxyOnStartup" -Action $action -Trigger $trigger -RunLevel Highest -Force
```

## 验证

重启后打开「设置 → 网络和 Internet → 代理」，「使用代理服务器」开关应为关闭状态。

或执行以下命令检查注册表：

```powershell
Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings" | Select ProxyEnable, ProxyServer
```

`ProxyEnable` 应为 `0`。

## 卸载

右键 `uninstall.ps1` → **使用 PowerShell 运行（以管理员身份）**，或手动执行：

```powershell
Unregister-ScheduledTask -TaskName "DisableProxyOnStartup" -Confirm:$false
```

## 许可

MIT
