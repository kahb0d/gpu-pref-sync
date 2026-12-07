# gpu-pref-sync

Force every app on a hybrid-graphics Windows laptop onto the **discrete GPU (dGPU)** when
plugged into AC power — and let Windows go back to the power-saving GPU on battery,
automatically. No admin rights, no per-app clicking.

Built and tested on an ASUS ROG Strix G16 (G614JV, i7-13650HX + RTX 4060).

## The problem

On Optimus-style hybrid-graphics laptops, Windows hands every newly launched app to the
**integrated GPU** by default. The only built-in control is
*Settings → System → Display → Graphics*, which is **per-app**: without setting
"High performance" app by app, everything renders on the iGPU.

Switching the MUX to "Ultimate / dGPU-only" mode does **not** help for external monitors:
the MUX only re-routes the *internal panel*. The external ports are physically hardwired —
on the G614JV, HDMI goes straight to the dGPU, while the USB-C (DP Alt Mode) display output
is wired through the Intel iGPU. The iGPU therefore stays alive and remains the default
adapter, and apps keep landing on it.

## What this does

- Sets the **system-wide default GPU preference** to the dGPU:
  `HKCU:\Software\Microsoft\DirectX → GpuPreference = 2` (DWORD).
  This is the same mechanism the per-app toggle writes, just at global scope — every app
  without an explicit per-app override now prefers the dGPU.
- **On battery**, the value is removed again so apps return to "let Windows decide"
  (the iGPU) and battery life survives.
- A **scheduled task** re-syncs on every power-source change
  (Kernel-Power event 105 in the System log), and a **logon entry** keeps the state correct
  after reboots.

Explicit per-app settings still take precedence over the global default, so apps you
deliberately pinned stay pinned.

## How it works

| Piece | What it is |
|---|---|
| `GpuPreference = 2` | The global default GPU preference (2 = high performance). DXGI gives this adapter to apps that don't ask for a specific one. |
| Kernel-Power event 105 | Fires on AC ↔ battery transitions. The task runs the sync script on each event. |
| `HKCU\...\Run → GPUPrefSync` | Re-runs the sync at logon so the registry always matches the current power source. |

Changes only affect apps **launched after** the change — already-running apps keep their GPU
until relaunched.

## Requirements

- Windows 10 (1903+) or Windows 11
- A hybrid-graphics laptop (Intel/AMD iGPU + NVIDIA dGPU)
- **No admin rights** — everything is per-user (HKCU registry, user-context task)

## Install

```powershell
git clone https://github.com/kahb0d/gpu-pref-sync.git
cd gpu-pref-sync\scripts
powershell -ExecutionPolicy Bypass -File .\setup-gpu-tasks.ps1
```

Setup copies the sync script to `%USERPROFILE%\Scripts`, registers the task and the logon
entry, and applies the setting immediately (it reads the real power state first).

### Verify

```powershell
# 2 = dGPU default active (you are on AC)
Get-ItemProperty 'HKCU:\Software\Microsoft\DirectX' -Name GpuPreference
```

Then check Task Manager → Details → add the *GPU* column: newly launched processes should
show the NVIDIA GPU. Unplug the charger and run the command again after a few seconds —
the value should be gone; plug back in and it returns.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\uninstall.ps1
```

Removes the task, the logon entry, the global preference and the installed script copy.
Per-app preferences you set yourself in Windows Settings are untouched.

## Caveats

- **External monitor scanout is not affected.** If your USB-C port is wired to the iGPU,
  the iGPU will still show usage while that monitor is connected — that is physical wiring.
  Apps render on the dGPU; the iGPU just scans out the display. Use the HDMI port (on the
  G614JV it is dGPU-direct) if you want the iGPU fully idle.
- Apps that pick their own adapter explicitly (some Vulkan games, in-app GPU selectors)
  keep doing so.
- Per-app overrides in *Settings → Display → Graphics* win over the global default.

## Files

| File | Purpose |
|---|---|
| `scripts/gpu-pref-sync.ps1` | The sync: AC → `GpuPreference=2`, battery → remove |
| `scripts/setup-gpu-tasks.ps1` | Install: copy script, register task + logon entry, apply now |
| `scripts/uninstall.ps1` | Remove everything the setup created |
