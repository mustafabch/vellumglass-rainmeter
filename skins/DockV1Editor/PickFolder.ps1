param(
    [string]$RainmeterExe,
    [string]$VarFile,
    [string]$PathKey = "Folder1Path",
    [string]$NameKey = "Folder1Name",
    [string]$CurrentPath = "",
    [string]$DockConfig = "",
    [string]$EditorConfig = ""
)

Add-Type -AssemblyName System.Windows.Forms

function Read-IniFileText {
    param([string]$Path)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
        return [System.Text.Encoding]::Unicode.GetString($bytes, 2, $bytes.Length - 2)
    }
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF) {
        return [System.Text.Encoding]::BigEndianUnicode.GetString($bytes, 2, $bytes.Length - 2)
    }
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        return [System.Text.Encoding]::UTF8.GetString($bytes, 3, $bytes.Length - 3)
    }
    return [System.Text.Encoding]::UTF8.GetString($bytes)
}

function Get-IniKeyValue {
    param([string]$Content, [string]$Key)
    $escaped = [regex]::Escape($Key)
    $match = [regex]::Match($Content, "(?m)^\s*$escaped\s*=(.*)$")
    if ($match.Success) {
        return $match.Groups[1].Value.Trim()
    }
    return ""
}

function Set-IniKeyValue {
    param([string]$Content, [string]$Key, [string]$Value)
    $escaped = [regex]::Escape($Key)
    $pattern = "(?m)^\s*$escaped\s*=.*$"
    $replacement = "$Key=$Value"
    if ([regex]::IsMatch($Content, $pattern)) {
        return [regex]::Replace($Content, $pattern, { param($m) $replacement }, 1)
    }
    $nl = if ($Content.Contains("`r`n")) { "`r`n" } else { "`n" }
    if ($Content -match "(?m)^\s*\[Variables\]\s*$") {
        return [regex]::Replace($Content, "(?m)^(\s*\[Variables\]\s*)$", { param($m) $m.Value + $nl + $replacement }, 1)
    }
    return $Content.TrimEnd() + $nl + $nl + "[Variables]" + $nl + $replacement + $nl
}

$existingContent = ""
$existingPath = ""
$existingName = ""
if ($VarFile -and (Test-Path -LiteralPath $VarFile)) {
    $existingContent = Read-IniFileText -Path $VarFile
    $existingPath = Get-IniKeyValue -Content $existingContent -Key $PathKey
    if ($NameKey) {
        $existingName = Get-IniKeyValue -Content $existingContent -Key $NameKey
    }
}

if (-not $CurrentPath) {
    $CurrentPath = $existingPath
}

$owner = $null
$dialog = $null
try {
    $owner = New-Object System.Windows.Forms.Form
    $owner.TopMost = $true
    $owner.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $owner.Width = 0
    $owner.Height = 0
    $owner.ShowInTaskbar = $false

    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = "Select folder for Dock V1"
    $dialog.ShowNewFolderButton = $true
    if ($CurrentPath -and (Test-Path -LiteralPath $CurrentPath -ErrorAction SilentlyContinue)) {
        $dialog.SelectedPath = $CurrentPath
    }

    if ($dialog.ShowDialog($owner) -eq [System.Windows.Forms.DialogResult]::OK) {
        $selected = $dialog.SelectedPath
        if ($VarFile -and (Test-Path -LiteralPath $VarFile)) {
            $updated = Set-IniKeyValue -Content $existingContent -Key $PathKey -Value $selected
            if ($NameKey) {
                $shouldAutoLabel = ([string]::IsNullOrWhiteSpace($existingName)) -or ([string]::IsNullOrWhiteSpace($existingPath))
                if ($shouldAutoLabel) {
                    $leaf = Split-Path -Path $selected -Leaf -ErrorAction SilentlyContinue
                    if (-not $leaf) { $leaf = $selected }
                    $updated = Set-IniKeyValue -Content $updated -Key $NameKey -Value $leaf
                }
            }
            $utf16LeBom = New-Object System.Text.UnicodeEncoding($false, $true)
            [System.IO.File]::WriteAllText($VarFile, $updated, $utf16LeBom)
        }

        if ($RainmeterExe -and (Test-Path -LiteralPath $RainmeterExe)) {
            Start-Sleep -Milliseconds 100
            if ($DockConfig) { & $RainmeterExe !Refresh $DockConfig }
            if ($EditorConfig) { & $RainmeterExe !Refresh $EditorConfig }
        }
    }
}
finally {
    if ($dialog) { $dialog.Dispose() }
    if ($owner) { $owner.Dispose() }
}
