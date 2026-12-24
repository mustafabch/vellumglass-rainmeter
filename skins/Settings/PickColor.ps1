param(
    [string]$VariablesPath = "",
    [string]$VarFile = "",
    [string]$TargetKey = "CurrentTargetRGB",
    [string]$VarKey = "",
    [string]$InitialRgb = "56,189,248",
    [string]$CurrentRGB = "",
    [string]$RainmeterExe = "",
    [string]$ThemeGroup = "VellumGlassGroup",
    [string]$ThemeMode = "Dark",
    [string]$ColorBgRGB = "16,22,34",
    [string]$BgAlpha = "120",
    [string]$StrokeAlpha = "70",
    [string]$SubTextAlpha = "195",
    [string]$WaveBackAlpha = "26",
    [string]$WaveFrontAlpha = "46"
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

function Parse-Rgb {
    param([string]$Value, [System.Drawing.Color]$Fallback)
    if ($Value -match '^\s*(\d{1,3})\s*,\s*(\d{1,3})\s*,\s*(\d{1,3})\s*$') {
        $r = [Math]::Min(255, [Math]::Max(0, [int]$Matches[1]))
        $g = [Math]::Min(255, [Math]::Max(0, [int]$Matches[2]))
        $b = [Math]::Min(255, [Math]::Max(0, [int]$Matches[3]))
        return [System.Drawing.Color]::FromArgb(255, $r, $g, $b)
    }
    return $Fallback
}

function Set-IniVariable {
    param([string]$Content, [string]$Key, [string]$Value)
    $pattern = "(?m)^$([regex]::Escape($Key))\s*=.*$"
    $replacement = "$Key=$Value"
    if ([regex]::IsMatch($Content, $pattern)) {
        return [regex]::Replace($Content, $pattern, $replacement, 1)
    }
    if ($Content -match '(?m)^\[Variables\]\s*$') {
        return [regex]::Replace($Content, '(?m)^(\[Variables\]\s*\r?\n)', "`$1$replacement`r`n", 1)
    }
    return "[Variables]`r`n$replacement`r`n" + $Content
}

if ([string]::IsNullOrWhiteSpace($VariablesPath)) {
    $VariablesPath = $VarFile
}
if ([string]::IsNullOrWhiteSpace($VariablesPath)) {
    throw "Variables.inc path was not provided"
}
if (-not [string]::IsNullOrWhiteSpace($VarKey)) {
    $TargetKey = $VarKey
}
if (-not [string]::IsNullOrWhiteSpace($CurrentRGB)) {
    $InitialRgb = $CurrentRGB
}

$validKeys = @("ColorAccentRGB", "ColorBgRGB", "ColorSurfaceRGB", "ColorStrokeRGB", "ColorTextRGB", "ColorSubTextRGB")
if ($validKeys -notcontains $TargetKey) {
    exit 0
}
if (-not (Test-Path -LiteralPath $VariablesPath)) {
    throw "Variables.inc not found: $VariablesPath"
}

$utf8Bom = New-Object System.Text.UTF8Encoding($true)
$fallback = [System.Drawing.Color]::FromArgb(255, 56, 189, 248)
$currentColor = Parse-Rgb -Value $InitialRgb -Fallback $fallback

$dialog = New-Object System.Windows.Forms.ColorDialog
$dialog.FullOpen = $true
$dialog.AnyColor = $true
$dialog.Color = $currentColor

if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
    exit 0
}

$content = [System.IO.File]::ReadAllText($VariablesPath, $utf8Bom)
$c = $dialog.Color
$rgb = "$($c.R),$($c.G),$($c.B)"

# Compute input box contrast from ThemeMode / effective background RGB (never accent!)
$effBgStr = if ($TargetKey -eq "ColorBgRGB") { $rgb } else { $ColorBgRGB }
$bgColor = Parse-Rgb -Value $effBgStr -Fallback ([System.Drawing.Color]::FromArgb(255, 16, 22, 34))
$bgLum = (0.299 * $bgColor.R + 0.587 * $bgColor.G + 0.114 * $bgColor.B)
$isLight = ($ThemeMode -eq "Light") -or ($bgLum -gt 145)

$inputBg = if ($isLight) { "255,255,255,215" } else { "24,28,40,185" }
$inputBgStrong = if ($isLight) { "255,255,255,240" } else { "16,20,30,235" }
$inputText = if ($isLight) { "18,24,38,255" } else { "240,244,255,255" }
$urgentColor = "235,87,87,255"

$content = Set-IniVariable -Content $content -Key "CurrentTargetRGB" -Value $rgb
$content = Set-IniVariable -Content $content -Key $TargetKey -Value $rgb
$content = Set-IniVariable -Content $content -Key "ActivePreset" -Value "None"
$content = Set-IniVariable -Content $content -Key "InputBgColor" -Value $inputBg
$content = Set-IniVariable -Content $content -Key "InputBgColorStrong" -Value $inputBgStrong
$content = Set-IniVariable -Content $content -Key "ColorInputText" -Value $inputText
$content = Set-IniVariable -Content $content -Key "ColorUrgent" -Value $urgentColor

if ($TargetKey -eq "ColorAccentRGB") {
    $content = Set-IniVariable -Content $content -Key "ColorAccent" -Value "$rgb,255"
    $content = Set-IniVariable -Content $content -Key "ColorIconPin" -Value "$rgb,255"
    $content = Set-IniVariable -Content $content -Key "WaveColorBack" -Value "$rgb,$WaveBackAlpha"
    $content = Set-IniVariable -Content $content -Key "WaveColorFront" -Value "$rgb,$WaveFrontAlpha"
} elseif ($TargetKey -eq "ColorBgRGB") {
    $content = Set-IniVariable -Content $content -Key "GlassFill" -Value "$rgb,$BgAlpha"
    $content = Set-IniVariable -Content $content -Key "ColorBg" -Value "$rgb,$BgAlpha"
} elseif ($TargetKey -eq "ColorSurfaceRGB") {
    $content = Set-IniVariable -Content $content -Key "ColorSurface" -Value "$rgb,$BgAlpha"
} elseif ($TargetKey -eq "ColorStrokeRGB") {
    $content = Set-IniVariable -Content $content -Key "GlassStroke" -Value "$rgb,$StrokeAlpha"
    $content = Set-IniVariable -Content $content -Key "ColorStroke" -Value "$rgb,$StrokeAlpha"
} elseif ($TargetKey -eq "ColorTextRGB") {
    $content = Set-IniVariable -Content $content -Key "ColorPrimary" -Value "$rgb,255"
    $content = Set-IniVariable -Content $content -Key "ColorText" -Value "$rgb,255"
} elseif ($TargetKey -eq "ColorSubTextRGB") {
    $content = Set-IniVariable -Content $content -Key "ColorSecondary" -Value "$rgb,$SubTextAlpha"
    $content = Set-IniVariable -Content $content -Key "ColorLabel" -Value "$rgb,$SubTextAlpha"
    $content = Set-IniVariable -Content $content -Key "ColorTextMuted" -Value "$rgb,165"
}

$content = $content -replace "`r?`n", "`r`n"
$tempBase = Join-Path (Split-Path -Parent $VariablesPath) ('.' + [System.IO.Path]::GetFileName($VariablesPath) + '.' + [Guid]::NewGuid().ToString('N'))
$tempPath = $tempBase + '.tmp'
$backupPath = $tempBase + '.bak'

try {
    [System.IO.File]::WriteAllText($tempPath, $content, $utf8Bom)
    [System.IO.File]::Replace($tempPath, $VariablesPath, $backupPath)
} finally {
    if (Test-Path -LiteralPath $tempPath) {
        Remove-Item -LiteralPath $tempPath -Force
    }
    if (Test-Path -LiteralPath $backupPath) {
        Remove-Item -LiteralPath $backupPath -Force
    }
}

if (-not [string]::IsNullOrWhiteSpace($RainmeterExe) -and (Test-Path -LiteralPath $RainmeterExe)) {
    Start-Sleep -Milliseconds 120
    & $RainmeterExe "!RefreshGroup" $ThemeGroup
}
