# Disable Proxy on Startup - 一键安装脚本
# 以管理员身份运行此脚本

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Disable Proxy on Startup - 安装程序" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 检查管理员权限
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "[错误] 请以管理员身份运行此脚本" -ForegroundColor Red
    Write-Host "右键 install.ps1 → 使用 PowerShell 运行（以管理员身份）" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "按任意键退出..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    exit 1
}

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$TargetScript = Join-Path $ScriptDir "DisableProxy.ps1"
$TaskName = "DisableProxyOnStartup"

Write-Host "[1/3] 检查脚本文件..." -ForegroundColor White
if (-not (Test-Path $TargetScript)) {
    Write-Host "[错误] 未找到 DisableProxy.ps1，请确保它与 install.ps1 在同一目录" -ForegroundColor Red
    exit 1
}
Write-Host "      脚本路径: $TargetScript" -ForegroundColor Green

Write-Host "[2/3] 删除旧任务（如果存在）..." -ForegroundColor White
try {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    Write-Host "      已清理旧任务" -ForegroundColor Green
} catch {
    # 旧任务不存在，忽略
}

Write-Host "[3/3] 创建计划任务..." -ForegroundColor White
$Action = New-ScheduledTaskAction -Execute "powershell.exe" `
    -Argument "-WindowStyle Hidden -NoProfile -ExecutionPolicy Bypass -File `"$TargetScript`""
$Trigger = New-ScheduledTaskTrigger -AtLogon
$Principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Highest
$Settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -MultipleInstances IgnoreNew

Register-ScheduledTask -TaskName $TaskName `
    -Action $Action `
    -Trigger $Trigger `
    -Principal $Principal `
    -Settings $Settings `
    -Force | Out-Null

Write-Host "      计划任务 '$TaskName' 已创建" -ForegroundColor Green

# 立即执行一次验证
Write-Host ""
Write-Host "[验证] 立即执行一次..." -ForegroundColor White
Start-ScheduledTask -TaskName $TaskName
Start-Sleep -Seconds 2

$ProxyEnable = (Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings").ProxyEnable
if ($ProxyEnable -eq 0) {
    Write-Host "      代理已关闭，安装成功！" -ForegroundColor Green
} else {
    Write-Host "      警告：代理状态未变化，请检查注册表权限" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  安装完成！下次开机代理将自动关闭。" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "如需卸载，运行 uninstall.ps1 或执行：" -ForegroundColor Gray
Write-Host "  Unregister-ScheduledTask -TaskName '$TaskName' -Confirm:`$false" -ForegroundColor Gray
Write-Host ""
Write-Host "按任意键退出..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
