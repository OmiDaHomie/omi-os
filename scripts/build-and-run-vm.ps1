# ==============================================================================
# Omi OS — Build Real Bootable ArchISO on Windows (via Docker) + Boot in QEMU VM
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\scripts\build-and-run-vm.ps1
# ==============================================================================
$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
$OutDir   = Join-Path $RepoRoot "out"

Write-Host "[Omi VM] Step 1/3: Checking Docker Desktop..." -ForegroundColor Cyan
docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "[Omi VM] Starting Docker Desktop..." -ForegroundColor Yellow
    docker desktop start
}

Write-Host "[Omi VM] Step 2/3: Building real bootable omi-os.iso inside Arch Linux container..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
docker run --rm --privileged `
    -v "${RepoRoot}:/work" `
    -w /work `
    archlinux:latest `
    bash -c "pacman -Syu --noconfirm archiso grub && sed -i 's/\r$//' scripts/build-iso.sh scripts/omi-* archiso/profiledef.sh && ./scripts/build-iso.sh /work/out"

$Iso = Get-ChildItem -Path $OutDir -Filter "omi-os-*.iso" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $Iso) { throw "ISO build finished without producing out/omi-os-*.iso" }
Write-Host "[Omi VM] Built ISO: $($Iso.FullName)" -ForegroundColor Green

Write-Host "[Omi VM] Step 3/3: Booting Omi OS in QEMU VM (4 GiB RAM, 4 vCPUs, 24 GiB virtual disk)..." -ForegroundColor Cyan
$Qemu = Get-Command qemu-system-x86_64 -ErrorAction SilentlyContinue
if (-not $Qemu) { $Qemu = Get-Item "C:\Program Files\qemu\qemu-system-x86_64.exe" -ErrorAction SilentlyContinue }
if (-not $Qemu) { throw "QEMU not found. Install with: winget install SoftwareFreedomConservancy.QEMU" }

$DiskImg = Join-Path $OutDir "omi-test-disk.qcow2"
if (-not (Test-Path $DiskImg)) {
    & (Join-Path (Split-Path $Qemu.FullName) "qemu-img.exe") create -f qcow2 $DiskImg 24G
}

$Ovmf = "C:\Program Files\qemu\share\edk2-x86_64-code.fd"
$ArgsList = @(
    "-m", "4096",
    "-smp", "4",
    "-accel", "whpx,kernel-irqchip=off",
    "-vga", "virtio",
    "-display", "sdl,gl=off",
    "-drive", "file=$DiskImg,format=qcow2,if=virtio",
    "-cdrom", $Iso.FullName,
    "-boot", "d"
)
if (Test-Path $Ovmf) {
    $ArgsList += @("-drive", "if=pflash,format=raw,readonly=on,file=$Ovmf")
}
& $Qemu.FullName @ArgsList
