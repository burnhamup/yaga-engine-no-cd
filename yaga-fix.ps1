# YagaEngine No-CD Fix
# Supports:
#   Putt-Putt: Pep's Birthday Surprise
#   Pajama Sam 4: Life Is Rough When You Lose Your Stuff!
#
# Patches the redbook initialization check in yagasound.dll.

$ErrorActionPreference = "Stop"

$FileName = "yagasound.dll"
$BackupName = "yagasound.dll.bak"

$OriginalBytes = [byte[]](0x0F, 0x95, 0xC0)
$PatchedBytes  = [byte[]](0xB0, 0x01, 0x90)

# Known supported DLL builds, indexed by original SHA-256.
$SupportedBuilds = @{
    "64E7D6009F09CC2C3A2B458A5AD7DD434E4E205F47688F2A9E5C143B0703ACEF" = @{
        Name = "Putt-Putt: Pep's Birthday Surprise"
        Offset = 0x37B5
        PatchedHash = "1E6A985401D3495E910C27A6ACDFF86C2E3FBC645FFCAE71AD247A703040A808"
    }

    "2BDC3FAA2AD1EA5D0ED12D91123611BAC386F0DAAFC91D3F9771FD772B6125DD" = @{
        Name = "Pajama Sam 4: Life Is Rough When You Lose Your Stuff!"
        Offset = 0x37C5
        PatchedHash = "19A09C87BD59A2563473978AE33D1E0B794A6A99F7F3CAFFBE53477875D13632"
    }
}

Write-Host ""
Write-Host "YagaEngine No-CD Fix" -ForegroundColor Cyan
Write-Host "--------------------"
Write-Host ""

# Locate the game directory.
$GameDirectoryInput = Read-Host "Enter the game installation directory (or press Enter to use this directory)"

if ([string]::IsNullOrWhiteSpace($GameDirectoryInput)) {
    $GameDirectory = (Get-Location).Path
}
else {
    $GameDirectory = $GameDirectoryInput.Trim().Trim([char]'"')
}

$GameDirectory = [System.IO.Path]::GetFullPath($GameDirectory)

$DllPath = Join-Path $GameDirectory $FileName
$BackupPath = Join-Path $GameDirectory $BackupName

if (-not (Test-Path -LiteralPath $DllPath -PathType Leaf)) {
    throw "Could not find $FileName in: $GameDirectory"
}

# Identify the DLL build.
$CurrentHash = (Get-FileHash -LiteralPath $DllPath -Algorithm SHA256).Hash

$Build = $SupportedBuilds[$CurrentHash]

if ($null -eq $Build) {
    # Check whether this is already one of our patched builds.
    foreach ($KnownBuild in $SupportedBuilds.Values) {
        if ($CurrentHash -eq $KnownBuild.PatchedHash) {
            Write-Host "This DLL is already patched." -ForegroundColor Yellow
            Write-Host "Detected build: $($KnownBuild.Name)"
            exit 0
        }
    }

    throw "Unsupported DLL version. No changes have been made.`nSHA256: $CurrentHash"
}

Write-Host "Detected build: $($Build.Name)" -ForegroundColor Green

# Check that the backup does not already exist.
if (Test-Path -LiteralPath $BackupPath) {
    throw "Backup already exists: $BackupPath. Refusing to overwrite it."
}

# Read and verify the patch location.
$Bytes = [System.IO.File]::ReadAllBytes($DllPath)
$Offset = [int]$Build.Offset

if ($Bytes.Length -lt ($Offset + $OriginalBytes.Length)) {
    throw "DLL is unexpectedly small."
}

for ($i = 0; $i -lt $OriginalBytes.Length; $i++) {
    if ($Bytes[$Offset + $i] -ne $OriginalBytes[$i]) {
        throw ("Unexpected bytes at offset 0x{0:X}. No changes have been made." -f ($Offset + $i))
    }
}

Write-Host ("Patch location verified at offset 0x{0:X}." -f $Offset) -ForegroundColor Green

# Create and verify the backup.
Copy-Item -LiteralPath $DllPath -Destination $BackupPath

$BackupHash = (Get-FileHash -LiteralPath $BackupPath -Algorithm SHA256).Hash

if ($BackupHash -ne $CurrentHash) {
    Remove-Item -LiteralPath $BackupPath -Force
    throw "Backup verification failed. Original DLL has not been modified."
}

Write-Host "Original DLL backed up." -ForegroundColor Green

# Apply and verify the patch.
try {
    $Stream = [System.IO.File]::Open(
        $DllPath,
        [System.IO.FileMode]::Open,
        [System.IO.FileAccess]::Write,
        [System.IO.FileShare]::None
    )

    try {
        $Stream.Position = $Offset
        $Stream.Write($PatchedBytes, 0, $PatchedBytes.Length)
        $Stream.Flush()
    }
    finally {
        $Stream.Dispose()
    }

    $ResultHash = (Get-FileHash -LiteralPath $DllPath -Algorithm SHA256).Hash

    if ($ResultHash -ne $Build.PatchedHash) {
        throw "Patched DLL hash does not match expected value."
    }
}
catch {
    Write-Warning "Patch failed. Restoring original DLL from backup."
    Copy-Item -LiteralPath $BackupPath -Destination $DllPath -Force
    throw
}

Write-Host ""
Write-Host "Patch applied successfully." -ForegroundColor Green
Write-Host "Detected build: $($Build.Name)"
Write-Host "Backup: $BackupPath"
Write-Host ""
Write-Host "You can now launch the game."
Write-Host ""
