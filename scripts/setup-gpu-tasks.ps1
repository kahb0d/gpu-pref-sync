# Installs gpu-pref-sync (no admin rights needed):
#   1. Copies scripts\gpu-pref-sync.ps1 to %USERPROFILE%\Scripts
#   2. Registers a scheduled task that runs it on power-source changes
#      (Kernel-Power event 105, System log)
#   3. Adds a HKCU Run entry so the state is correct after every logon
#   4. Runs the sync once, so the setting is applied immediately

$ErrorActionPreference = 'Stop'

$src    = Join-Path $PSScriptRoot 'gpu-pref-sync.ps1'
$dstDir = Join-Path $env:USERPROFILE 'Scripts'
$dst    = Join-Path $dstDir 'gpu-pref-sync.ps1'

New-Item -ItemType Directory -Path $dstDir -Force | Out-Null
Copy-Item $src $dst -Force

$action = New-ScheduledTaskAction -Execute 'powershell.exe' `
    -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$dst`""

$triggerClass = Get-CimClass -ClassName MSFT_TaskEventTrigger -Namespace Root/Microsoft/Windows/TaskScheduler
$trigger = New-CimInstance -CimClass $triggerClass -ClientOnly
$trigger.Enabled = $true
$trigger.Subscription = '<QueryList><Query><Select Path="System">*[System[Provider[@Name="Microsoft-Windows-Kernel-Power"] and (EventID=105)]]</Select></Query></QueryList>'

Register-ScheduledTask -TaskName 'GPU Pref Sync (Power)' `
    -Action $action -Trigger $trigger `
    -Description 'Syncs the global GPU preference when the power source changes (AC = dGPU default, battery = Windows decides).' `
    -Force | Out-Null

$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
Set-ItemProperty -Path $run -Name 'GPUPrefSync' `
    -Value "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$dst`""

& $dst   # apply immediately using the real power state

Write-Host ''
Write-Host 'Installed:'
Write-Host "  script:      $dst"
Write-Host '  task:        GPU Pref Sync (Power)'
Write-Host '  logon entry: HKCU:\Software\Microsoft\Windows\CurrentVersion\Run\GPUPrefSync'
Write-Host ''
Write-Host 'Current GpuPreference value (2 = dGPU default, empty = Windows decides):'
Get-ItemProperty 'HKCU:\Software\Microsoft\DirectX' -Name GpuPreference -ErrorAction SilentlyContinue |
    Select-Object -ExpandProperty GpuPreference
