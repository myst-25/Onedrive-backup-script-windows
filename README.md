# OneDrive Backup Script

A PowerShell automation script that pins your OneDrive files offline, mirrors them to a local staging folder, and packages everything into a single ZIP file. Running the script again updates the staging folder and replaces the ZIP with fresh content — no duplicates, just one clean updated backup every time.

**Author:** [Myst-25](https://github.com/Myst-25)  
**Contact:** [Telegram @Myst_25](https://t.me/Myst_25)

***

## What This Script Does

1. **Pins OneDrive files offline** — uses `attrib +p -u` to force every file and folder in your OneDrive to be downloaded and kept on the device, so they are available without an internet connection.
2. **Mirrors files to a staging folder** — uses `robocopy /MIR` to copy all files from your OneDrive to a local staging folder. On subsequent runs it only copies changed/new files and removes anything deleted from the source.
3. **Rebuilds the ZIP** — deletes the previous ZIP (if it exists) and creates a fresh one from the staging folder using `Compress-Archive`.
4. **Shows errors and pauses** — wraps everything in `try/catch/finally` so if anything goes wrong the error is shown in red and the window stays open until you press Enter.

***

## Requirements

| Requirement | Details |
|---|---|
| **OS** | Windows 10 or Windows 11 |
| **PowerShell** | Version 5.1 or later (built-in on Windows 10/11) |
| **OneDrive** | Must be installed and signed in |
| **Disk space** | Enough free space on the destination drive to hold a full copy of your OneDrive |
| **Permissions** | Run as a normal user — no admin rights required |

***

## Folder Structure

After running the script, your disk will look like this:

```
C:\Users\(username)\Desktop\onedrive\
├── BackedUpFolders\             ← Mirror copy of your OneDrive (updated each run)
│   ├── Documents\
│   ├── Pictures\
│   └── ...
└── onedrivebackup.zip           ← Final ZIP (replaced each run)

C:\Users\myst25\Desktop\Exports\logs\
└── robocopy.log                 ← Detailed copy log
```

***

## Configuration — What to Change

Open `Build-OneDriveZip1.ps1` in Notepad or any text editor and edit only the four path lines at the top. Each line has a comment explaining what it is:

```powershell
$SourcePath = "C:\Users\(username)\OneDrive"
# ↑ Replace (username) with your actual Windows username

$StagePath  = "C:\Users\User\Desktop\onedrive\BackedUpFolders"
# ↑ The folder where your OneDrive files will be copied to

$ZipPath    = "C:\Users\User\Desktop\onedrive\onedrivebackup.zip"
# ↑ The folder path and filename for the output ZIP

$LogPath    = "C:\Users\myst25\Desktop\Exports\logs\robocopy.log"
# ↑ Where the Robocopy log file is saved
```

| Variable | What it is | What to change |
|---|---|---|
| `$SourcePath` | Your OneDrive folder | Replace `(username)` with your Windows username |
| `$StagePath` | Where files are copied locally | Any folder on any drive — must NOT be inside OneDrive |
| `$ZipPath` | Full path and filename of the output ZIP | Change drive, folder, or filename as needed |
| `$LogPath` | Where the Robocopy log is saved | Can be in the same folder as `$ZipPath` |

> ⚠️ **Important:** Do not put `$StagePath` inside your OneDrive folder. Robocopy mirrors the source into the destination, so copying OneDrive into itself will cause a loop.

> ⚠️ **Important:** Make sure all paths are on a drive that exists on your PC. If you do not have a `D:` drive, use `C:` paths instead.

### Finding your OneDrive path

Run this in PowerShell to confirm the exact path:

```powershell
Get-ChildItem "C:\Users\$env:USERNAME" -Directory | Where-Object { $_.Name -like "*OneDrive*" } | Select-Object FullName
```

***

## How to Run

### Option 1 — Run the .ps1 directly

1. Right-click `Build-OneDriveZip1.ps1`
2. Select **Run with PowerShell**

### Option 2 — Double-click launcher (recommended)

Create a file called `RunBackup.bat` in the same folder as the script with this content:

```bat
powershell.exe -NoProfile -ExecutionPolicy Bypass -NoExit -File "%~dp0Build-OneDriveZip1.ps1"
```

Double-click the `.bat` file to run. The `-NoExit` flag keeps the window open after the script finishes so you can read the result.

***

## What Happens on Each Run

| Step | First Run | Second Run (and after) |
|---|---|---|
| OneDrive pin | Pins all files offline | Pins again (safe to repeat) |
| Staging folder (`BackedUpFolders`) | Created and filled | Updated — new/changed files copied, deleted files removed |
| ZIP file (`onedrivebackup.zip`) | Created fresh | Old ZIP deleted, new ZIP created with current content |
| Log file (`robocopy.log`) | Created | Overwritten with latest Robocopy output |

***

## Understanding the Output

When the script runs you will see messages like:

```
Making OneDrive files available offline...
Copying files to staging folder...
Creating zip file...

Backup completed successfully.

Press Enter to close:
```

If an error occurs it is shown in **red** with the log path in **yellow**:

```
ERROR: Robocopy failed with exit code 16. Check log: ...
Read the log here: ...

Press Enter to close:
```

### Robocopy exit codes

| Code | Meaning |
|---|---|
| 0 | No files copied — source and destination already match |
| 1 | Files copied successfully |
| 2–7 | Partial success or extra files — generally fine |
| 8+ | At least one copy failure — check the log |
| 16 | Fatal error, usually wrong source path |

***

## Troubleshooting

**`The system cannot find the file specified` (exit code 16)**  
Your `$SourcePath` is wrong. Replace `(username)` with your actual Windows username. Run the path-finder command in the Configuration section above to confirm the exact OneDrive path.

**`Cannot find drive. A drive with the name 'D' does not exist`**  
Your PC does not have a D: drive. Change `$ZipPath` and `$LogPath` to use `C:` instead.

**Script is blocked by PowerShell execution policy**  
Use the `.bat` launcher with `-ExecutionPolicy Bypass` as shown above, or run this once in PowerShell:
```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

**ZIP is very large or takes a long time**  
OneDrive can contain a lot of data. Make sure the destination drive has enough free space before running. Check OneDrive size in File Explorer by right-clicking the OneDrive folder → Properties.

***

## Full Script

```powershell
$ErrorActionPreference = 'Stop'

$SourcePath = "C:\Users\(username)\OneDrive"  # add your username
$StagePath  = "C:\Users\User\Desktop\onedrive\BackedUpFolders"  # add your folders where your files will be copied
$ZipPath    = "C:\Users\User\Desktop\onedrive\onedrivebackup.zip"  # add folder name and the name for the zip file
$LogPath    = "C:\Users\myst25\Desktop\Exports\logs\robocopy.log"  # add a log file as per your wish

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
```

***

## License

Free to use and modify. Credit appreciated but not required.  
For questions or suggestions, reach out on [Telegram @Myst_25](https://t.me/Myst_25).
