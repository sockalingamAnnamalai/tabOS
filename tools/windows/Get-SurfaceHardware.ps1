# Surface Go hardware identification (run in Windows PowerShell; no admin needed).
# Read-only: it changes nothing. It does NOT read personal files.
#
# Usage: right-click Start > Terminal (or PowerShell), then run:
#   powershell -ExecutionPolicy Bypass -File .\Get-SurfaceHardware.ps1
# It saves surface-hardware.txt on your Desktop. Send that file back.

$out = Join-Path ([Environment]::GetFolderPath('Desktop')) 'surface-hardware.txt'
$lines = New-Object System.Collections.Generic.List[string]
function Add($t) { $lines.Add([string]$t) }
function Section($t) { Add ''; Add "### $t" }

$cs = Get-CimInstance Win32_ComputerSystem
$bios = Get-CimInstance Win32_BIOS
Section 'Model'
Add "Manufacturer: $($cs.Manufacturer)"
Add "Model: $($cs.Model)"
Add "SystemSKU: $($cs.SystemSKUNumber)"
Add "Firmware (UEFI) version: $($bios.SMBIOSBIOSVersion)  date: $($bios.ReleaseDate)"

Section 'CPU and memory'
Get-CimInstance Win32_Processor | ForEach-Object { Add "$($_.Name)  cores=$($_.NumberOfCores) threads=$($_.NumberOfLogicalProcessors)" }
Add ("RAM: {0:N1} GB" -f ($cs.TotalPhysicalMemory / 1GB))

Section 'Graphics'
Get-CimInstance Win32_VideoController | ForEach-Object { Add "$($_.Name)  $($_.PNPDeviceID)" }

Section 'Internal storage'
Get-PhysicalDisk | ForEach-Object { Add ("{0}  bus={1}  media={2}  size={3:N0} GB" -f $_.FriendlyName, $_.BusType, $_.MediaType, ($_.Size / 1GB)) }

Section 'Security (matters before booting another OS)'
try { Add "Secure Boot enabled: $(Confirm-SecureBootUEFI)" } catch { Add 'Secure Boot: could not read (needs admin)' }
try {
  $bl = Get-BitLockerVolume -MountPoint 'C:' -ErrorAction Stop
  Add "BitLocker/Device encryption on C: $($bl.ProtectionStatus) ($($bl.VolumeStatus))"
} catch { Add 'BitLocker status: could not read (needs admin; check Settings > Privacy & security > Device encryption)' }

$classes = @{
  'Network'   = 'Wi-Fi / network'
  'Bluetooth' = 'Bluetooth'
  'HIDClass'  = 'Touch, pen and HID'
  'Sensor'    = 'Sensors (rotation)'
  'MEDIA'     = 'Audio'
  'Camera'    = 'Cameras'
  'Image'     = 'Cameras (imaging)'
  'Battery'   = 'Battery'
  'System'    = 'System (Surface drivers)'
}
foreach ($c in $classes.Keys) {
  Section $classes[$c]
  Get-PnpDevice -Class $c -PresentOnly -ErrorAction SilentlyContinue |
    Where-Object { $c -ne 'System' -or $_.FriendlyName -match 'Surface|Serial IO|I2C|Integrated Sensor|ISH' } |
    ForEach-Object { Add "$($_.FriendlyName)  [$($_.InstanceId -replace '\\[^\\]*$','')]" }
}

$lines | Set-Content -Encoding UTF8 $out
Write-Host "Saved: $out"
