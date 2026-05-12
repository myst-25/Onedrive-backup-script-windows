$ErrorActionPreference = 'Stop'

$SourcePath = "C:\Users\(username)\OneDrive"  # add your username
$StagePath  = "C:\Users\User\Desktop\onedrive\BackedUpFolders" # add your folders where your files will be copied 
$ZipPath    = "C:\Users\User\Desktop\onedrive\onedrivebackup.zip" # add folder name and the name for the zip file
$LogPath    = "C:\Users\myst25\Desktop\Exports\logs\robocopy.log" # add a log file as per your wish 

try {
    New-Item -ItemType Directory -Path $StagePath -Force | Out-Null
    New-Item -ItemType Directory -Path (Split-Path $ZipPath) -Force | Out-Null
    New-Item -ItemType Directory -Path (Split-Path $LogPath) -Force | Out-Null

    if (-not (Test-Path $SourcePath)) {
        throw "Source folder not found: $SourcePath"
    }

    Write-Host "Making OneDrive files available offline..."
    attrib +p -u "$SourcePath\*" /s /d | Out-Null

    Write-Host "Copying files to staging folder..."
    robocopy "$SourcePath" "$StagePath" /MIR /Z /J /R:2 /W:5 /XJ /MT:16 /TEE /LOG:"$LogPath"

    $rc = $LASTEXITCODE
    if ($rc -ge 8) {
        throw "Robocopy failed with exit code $rc. Check log: $LogPath"
    }

    Write-Host "Creating zip file..."
    if (Test-Path $ZipPath) {
        Remove-Item $ZipPath -Force
    }

    Compress-Archive -Path "$StagePath\*" -DestinationPath $ZipPath -CompressionLevel Optimal -Force

    Write-Host ""
    Write-Host "Backup completed successfully." -ForegroundColor Green
}
catch {
    Write-Host ""
    Write-Host "ERROR: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Read the log here: $LogPath" -ForegroundColor Yellow
}
finally {
    Write-Host ""
    Read-Host "Press Enter to close"
}