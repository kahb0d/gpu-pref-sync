# Removes everything setup-gpu-tasks.ps1 created:
#   - scheduled task 'GPU Pref Sync (Power)'
#   - HKCU Run entry 'GPUPrefSync'
#   - the global GpuPreference value
#   - the installed copy at %USERPROFILE%\Scripts\gpu-pref-sync.ps1
# Per-app preferences set in Windows Settings are left untouched.

$ErrorActionPreference = 'SilentlyContinue'

Unregister-ScheduledTask -TaskName 'GPU Pref Sync (Power)' -Confirm:$false
Remove-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'GPUPrefSync'
Remove-ItemProperty 'HKCU:\Software\Microsoft\DirectX' -Name 'GpuPreference'
Remove-Item (Join-Path $env:USERPROFILE 'Scripts\gpu-pref-sync.ps1')

Write-Host 'Removed: task, logon entry, global GPU preference, installed script copy.'
Write-Host 'Already-running apps keep their current GPU until they are relaunched.'
