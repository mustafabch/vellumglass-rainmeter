param(
    [Parameter(Mandatory = $false)]
    [ValidateRange(0, 100)]
    [int]$Strength = 50,

    [Parameter(Mandatory = $false)]
    [string]$OutFile = "",

    [Parameter(Mandatory = $false)]
    [string]$RainmeterExe = "",

    [Parameter(Mandatory = $false)]
    [string]$ThemeGroup = ""
)

$ErrorActionPreference = 'Stop'

# Resolve default output path relative to this script (..\..\@Resources\Wallpaper\blurred.png)
if ([string]::IsNullOrWhiteSpace($OutFile)) {
    $skinsRoot = Split-Path -Parent $PSScriptRoot
    $themeRoot = Split-Path -Parent $skinsRoot
    $OutFile = Join-Path $themeRoot '@Resources\Wallpaper\blurred.png'
}

$outDir = Split-Path -Parent $OutFile
if (-not (Test-Path $outDir)) {
    New-Item -ItemType Directory -Path $outDir -Force | Out-Null
}

# 1. Read active wallpaper path from registry, falling back to TranscodedWallpaper
$desktopReg = Get-ItemProperty -Path 'HKCU:\Control Panel\Desktop' -ErrorAction SilentlyContinue
$wallpaperPath = if ($desktopReg) { [string]$desktopReg.WallPaper } else { '' }
$wallpaperStyle = if ($desktopReg -and $null -ne $desktopReg.WallpaperStyle) { [int]$desktopReg.WallpaperStyle } else { 10 }
$tileWallpaper = if ($desktopReg -and $null -ne $desktopReg.TileWallpaper) { [int]$desktopReg.TileWallpaper } else { 0 }

if ([string]::IsNullOrWhiteSpace($wallpaperPath) -or -not (Test-Path -LiteralPath $wallpaperPath)) {
    $transcoded = Join-Path $env:APPDATA 'Microsoft\Windows\Themes\TranscodedWallpaper'
    if (Test-Path -LiteralPath $transcoded) {
        $wallpaperPath = $transcoded
    } else {
        throw "Could not locate current wallpaper (WallPaper='$wallpaperPath', TranscodedWallpaper missing)."
    }
}

# 2. Target primary screen size (single-monitor assumption; matches MonitorOriginX/Y=0)
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
$screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$targetW = $screen.Width
$targetH = $screen.Height

# 3. Fit wallpaper to screen dimensions matching Windows WallpaperStyle:
#    10=Fill (cover crop, default), 6=Fit (letterbox), 2=Stretch, 0+Tile=Tile, 0=Center, 22=Span->Fill
$srcBmp = [System.Drawing.Bitmap]::FromFile($wallpaperPath)
$fitBmp = New-Object System.Drawing.Bitmap($targetW, $targetH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($fitBmp)
$g.Clear([System.Drawing.Color]::Black)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality

$sw = [double]$srcBmp.Width
$sh = [double]$srcBmp.Height
if ($wallpaperStyle -eq 2) {
    # Stretch
    $g.DrawImage($srcBmp, 0, 0, $targetW, $targetH)
} elseif ($wallpaperStyle -eq 6) {
    # Fit (contain)
    $scale = [Math]::Min($targetW / $sw, $targetH / $sh)
    $dw = [int][Math]::Round($sw * $scale)
    $dh = [int][Math]::Round($sh * $scale)
    $dx = [int](($targetW - $dw) / 2)
    $dy = [int](($targetH - $dh) / 2)
    $g.DrawImage($srcBmp, $dx, $dy, $dw, $dh)
} elseif ($wallpaperStyle -eq 0 -and $tileWallpaper -eq 1) {
    # Tile
    for ($ty = 0; $ty -lt $targetH; $ty += $srcBmp.Height) {
        for ($tx = 0; $tx -lt $targetW; $tx += $srcBmp.Width) {
            $g.DrawImage($srcBmp, $tx, $ty, $srcBmp.Width, $srcBmp.Height)
        }
    }
} elseif ($wallpaperStyle -eq 0) {
    # Center
    $dx = [int](($targetW - $srcBmp.Width) / 2)
    $dy = [int](($targetH - $srcBmp.Height) / 2)
    $g.DrawImage($srcBmp, $dx, $dy, $srcBmp.Width, $srcBmp.Height)
} else {
    # Fill (10) / Span (22) -> cover crop centered
    $scale = [Math]::Max($targetW / $sw, $targetH / $sh)
    $dw = [int][Math]::Ceiling($sw * $scale)
    $dh = [int][Math]::Ceiling($sh * $scale)
    $dx = [int](($targetW - $dw) / 2)
    $dy = [int](($targetH - $dh) / 2)
    $g.DrawImage($srcBmp, $dx, $dy, $dw, $dh)
}
$g.Dispose()
$srcBmp.Dispose()

# Map Strength (0..100) to Gaussian sigma in screen pixels
$sigma = if ($Strength -le 0) { 0.0 } else { [Math]::Round(1.0 + ($Strength / 100.0) * 28.0, 1) }

$runId = "$PID.$([Guid]::NewGuid().ToString('N'))"
$tmpOut = "$OutFile.$runId.tmp.png"
$tmpFit = "$OutFile.$runId.fit.tmp.png"

try {
    $magick = Get-Command magick -ErrorAction SilentlyContinue
    if ($magick -and $sigma -gt 0) {
        # Preferred: ImageMagick Gaussian blur
        $fitBmp.Save($tmpFit, [System.Drawing.Imaging.ImageFormat]::Png)
        $fitBmp.Dispose()
        $fitBmp = $null
        & $magick.Source $tmpFit -blur "0x$sigma" $tmpOut
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $tmpOut)) {
            throw "ImageMagick blur failed (exit $LASTEXITCODE)."
        }
        $backend = "ImageMagick (0x$sigma)"
    } elseif ($sigma -le 0) {
        $fitBmp.Save($tmpOut, [System.Drawing.Imaging.ImageFormat]::Png)
        $fitBmp.Dispose()
        $fitBmp = $null
        $backend = "None (0px)"
    } else {
        # Pure PowerShell/.NET fallback: 3-pass separable box blur at half resolution
        # (approximates true Gaussian via Central Limit Theorem, O(W*H) speed)
        Add-Type -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class FastBlur {
    private static void BoxBlurH(int[] src, int[] dst, int w, int h, int r) {
        double iarr = 1.0 / (r + r + 1);
        for (int y = 0; y < h; y++) {
            int ti = y * w;
            int li = ti;
            int ri = ti + r;
            int fv = src[ti];
            int lv = src[ti + w - 1];
            int fvR = (fv >> 16) & 0xFF, fvG = (fv >> 8) & 0xFF, fvB = fv & 0xFF;
            int lvR = (lv >> 16) & 0xFF, lvG = (lv >> 8) & 0xFF, lvB = lv & 0xFF;
            int valR = (r + 1) * fvR, valG = (r + 1) * fvG, valB = (r + 1) * fvB;
            for (int j = 0; j < r; j++) {
                int p = src[ti + Math.Min(j, w - 1)];
                valR += (p >> 16) & 0xFF; valG += (p >> 8) & 0xFF; valB += p & 0xFF;
            }
            for (int j = 0; j <= r; j++) {
                int p = (ri < ti + w) ? src[ri] : lv;
                ri++;
                valR += ((p >> 16) & 0xFF) - fvR;
                valG += ((p >> 8) & 0xFF) - fvG;
                valB += (p & 0xFF) - fvB;
                dst[ti++] = (0xFF << 24) | ((int)(valR * iarr) << 16) | ((int)(valG * iarr) << 8) | (int)(valB * iarr);
            }
            for (int j = r + 1; j < w - r; j++) {
                int pAdd = src[ri++];
                int pSub = src[li++];
                valR += ((pAdd >> 16) & 0xFF) - ((pSub >> 16) & 0xFF);
                valG += ((pAdd >> 8) & 0xFF) - ((pSub >> 8) & 0xFF);
                valB += (pAdd & 0xFF) - (pSub & 0xFF);
                dst[ti++] = (0xFF << 24) | ((int)(valR * iarr) << 16) | ((int)(valG * iarr) << 8) | (int)(valB * iarr);
            }
            for (int j = w - r; j < w; j++) {
                int pSub = src[li++];
                valR += lvR - ((pSub >> 16) & 0xFF);
                valG += lvG - ((pSub >> 8) & 0xFF);
                valB += lvB - (pSub & 0xFF);
                dst[ti++] = (0xFF << 24) | ((int)(valR * iarr) << 16) | ((int)(valG * iarr) << 8) | (int)(valB * iarr);
            }
        }
    }

    private static void BoxBlurT(int[] src, int[] dst, int w, int h, int r) {
        double iarr = 1.0 / (r + r + 1);
        for (int x = 0; x < w; x++) {
            int ti = x;
            int li = ti;
            int ri = ti + r * w;
            int fv = src[ti];
            int lv = src[ti + w * (h - 1)];
            int fvR = (fv >> 16) & 0xFF, fvG = (fv >> 8) & 0xFF, fvB = fv & 0xFF;
            int lvR = (lv >> 16) & 0xFF, lvG = (lv >> 8) & 0xFF, lvB = lv & 0xFF;
            int valR = (r + 1) * fvR, valG = (r + 1) * fvG, valB = (r + 1) * fvB;
            for (int j = 0; j < r; j++) {
                int p = src[ti + Math.Min(j, h - 1) * w];
                valR += (p >> 16) & 0xFF; valG += (p >> 8) & 0xFF; valB += p & 0xFF;
            }
            for (int j = 0; j <= r; j++) {
                int p = (j + r < h) ? src[ri] : lv;
                ri += w;
                valR += ((p >> 16) & 0xFF) - fvR;
                valG += ((p >> 8) & 0xFF) - fvG;
                valB += (p & 0xFF) - fvB;
                dst[ti] = (0xFF << 24) | ((int)(valR * iarr) << 16) | ((int)(valG * iarr) << 8) | (int)(valB * iarr);
                ti += w;
            }
            for (int j = r + 1; j < h - r; j++) {
                int pAdd = src[ri];
                int pSub = src[li];
                ri += w; li += w;
                valR += ((pAdd >> 16) & 0xFF) - ((pSub >> 16) & 0xFF);
                valG += ((pAdd >> 8) & 0xFF) - ((pSub >> 8) & 0xFF);
                valB += (pAdd & 0xFF) - (pSub & 0xFF);
                dst[ti] = (0xFF << 24) | ((int)(valR * iarr) << 16) | ((int)(valG * iarr) << 8) | (int)(valB * iarr);
                ti += w;
            }
            for (int j = h - r; j < h; j++) {
                int pSub = src[li];
                li += w;
                valR += lvR - ((pSub >> 16) & 0xFF);
                valG += lvG - ((pSub >> 8) & 0xFF);
                valB += lvB - (pSub & 0xFF);
                dst[ti] = (0xFF << 24) | ((int)(valR * iarr) << 16) | ((int)(valG * iarr) << 8) | (int)(valB * iarr);
                ti += w;
            }
        }
    }

    public static Bitmap GaussianApprox(Bitmap src, int targetW, int targetH, int radiusHalfScale) {
        int r = Math.Max(1, Math.Min(radiusHalfScale, Math.Min(src.Width, src.Height) / 4));
        Rectangle rect = new Rectangle(0, 0, src.Width, src.Height);
        BitmapData data = src.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
        int len = src.Width * src.Height;
        int[] bufA = new int[len];
        int[] bufB = new int[len];
        Marshal.Copy(data.Scan0, bufA, 0, len);
        for (int pass = 0; pass < 3; pass++) {
            BoxBlurH(bufA, bufB, src.Width, src.Height, r);
            BoxBlurT(bufB, bufA, src.Width, src.Height, r);
        }
        Marshal.Copy(bufA, 0, data.Scan0, len);
        src.UnlockBits(data);

        Bitmap outBmp = new Bitmap(targetW, targetH, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(outBmp)) {
            g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
            g.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.HighQuality;
            g.DrawImage(src, 0, 0, targetW, targetH);
        }
        return outBmp;
    }
}
'@ -ReferencedAssemblies System.Drawing

        $halfW = [Math]::Max(64, [int]($targetW / 2))
        $halfH = [Math]::Max(64, [int]($targetH / 2))
        $smallBmp = New-Object System.Drawing.Bitmap($halfW, $halfH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $sg = [System.Drawing.Graphics]::FromImage($smallBmp)
        $sg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBilinear
        $sg.DrawImage($fitBmp, 0, 0, $halfW, $halfH)
        $sg.Dispose()
        $fitBmp.Dispose()
        $fitBmp = $null

        $rHalf = [Math]::Max(1, [int][Math]::Round($sigma / 2.0))
        $blurredBmp = [FastBlur]::GaussianApprox($smallBmp, $targetW, $targetH, $rHalf)
        $smallBmp.Dispose()
        $blurredBmp.Save($tmpOut, [System.Drawing.Imaging.ImageFormat]::Png)
        $blurredBmp.Dispose()
        $backend = ".NET 3-pass box blur (sigma~$sigma, rHalf=$rHalf)"
    }

    Move-Item -Path $tmpOut -Destination $OutFile -Force
    Write-Output "Generated '$OutFile' (${targetW}x${targetH}) from '$wallpaperPath' using $backend."

    if (-not [string]::IsNullOrWhiteSpace($RainmeterExe) -and (Test-Path -LiteralPath $RainmeterExe) -and -not [string]::IsNullOrWhiteSpace($ThemeGroup)) {
        & $RainmeterExe "!RefreshGroup" $ThemeGroup
    }
} finally {
    if ($null -ne $fitBmp) { $fitBmp.Dispose() }
    if (Test-Path -LiteralPath $tmpFit) { Remove-Item -LiteralPath $tmpFit -Force -ErrorAction SilentlyContinue }
    if (Test-Path -LiteralPath $tmpOut) { Remove-Item -LiteralPath $tmpOut -Force -ErrorAction SilentlyContinue }
}
