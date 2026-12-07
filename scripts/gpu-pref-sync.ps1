# Keeps the global Windows GPU preference synced to power state.
#   On AC power -> GpuPreference=2  (all apps prefer the NVIDIA dGPU)
#   On battery  -> value removed    (Windows decides; iGPU saves battery)
# Per-app overrides in Settings > Display > Graphics still take precedence.

$key = 'HKCU:\Software\Microsoft\DirectX'
Add-Type -AssemblyName System.Windows.Forms
$online = [System.Windows.Forms.SystemInformation]::PowerStatus.PowerLineStatus -eq 'Online'

if ($online) {
    Set-ItemProperty -Path $key -Name 'GpuPreference' -Value 2 -Type DWord
} else {
    Remove-ItemProperty -Path $key -Name 'GpuPreference' -ErrorAction SilentlyContinue
}
