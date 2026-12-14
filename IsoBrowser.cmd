<# :
@echo off
set "ISO_SELF=%~f0"
start "" /min conhost.exe powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command "& ([scriptblock]::Create((Get-Content -LiteralPath $env:ISO_SELF -Raw -Encoding UTF8)))"
exit /b
#>
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

trap {
    [void][System.Windows.Forms.MessageBox]::Show("$_", 'IsoBrowser')
    exit 1
}

$root = Join-Path $env:TEMP 'iso-browser'

function Find-Browser($exe, $subPath) {
    $paths = @()
    foreach ($hive in 'HKCU:', 'HKLM:') {
        $key = "$hive\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\$exe"
        if (Test-Path $key) { $paths += (Get-ItemProperty $key).'(default)' }
    }
    foreach ($base in $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LocalAppData) {
        if ($base) { $paths += Join-Path $base $subPath }
    }
    $paths | Where-Object { $_ } | ForEach-Object { $_.Trim('"') } |
        Where-Object { Test-Path $_ } | Select-Object -First 1
}

$browsers = [ordered]@{}
foreach ($b in @(
    @('Chrome',  'chrome.exe',  'Google\Chrome\Application\chrome.exe'),
    @('Edge',    'msedge.exe',  'Microsoft\Edge\Application\msedge.exe'),
    @('Firefox', 'firefox.exe', 'Mozilla Firefox\firefox.exe'))) {
    $path = Find-Browser $b[1] $b[2]
    if ($path) { $browsers[$b[0]] = $path }
}

# Browsers added by the user
$appDir = Join-Path $env:LocalAppData 'IsoBrowser'
$configPath = Join-Path $appDir 'browsers.json'
$custom = @{}
if (Test-Path $configPath) {
    try {
        $saved = Get-Content -LiteralPath $configPath -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($item in $saved) {
            if (Test-Path -LiteralPath $item.Path) {
                $browsers[$item.Name] = $item.Path
                $custom[$item.Name] = $item.Path
            }
        }
    } catch { }  # unreadable file: keep the detected browsers
}

function Save-CustomBrowsers {
    [void](New-Item -ItemType Directory -Path $appDir -Force)
    $list = @($custom.Keys | ForEach-Object { @{ Name = $_; Path = $custom[$_] } })
    ConvertTo-Json -InputObject $list | Set-Content -LiteralPath $configPath -Encoding UTF8
}

function ConvertTo-SafeUrl([string]$text) {
    $text = $text.Trim()
    if (-not $text -or $text -eq 'about:blank') { return 'about:blank' }
    if (Test-Path -LiteralPath $text -PathType Leaf) {
        $text = (Resolve-Path -LiteralPath $text).ProviderPath
    } elseif ($text -notmatch '^(https?|file)://') {
        $text = "https://$text"
    }
    $uri = $null
    if (-not [uri]::TryCreate($text, [UriKind]::Absolute, [ref]$uri) -or
        $uri.Scheme -notin 'http', 'https', 'file') { throw "Invalid address : $text" }
    # AbsoluteUri escapes spaces and quotes: no argument injection
    $uri.AbsoluteUri
}

function Test-ProfileInUse([string]$dir) {
    $id = Split-Path $dir -Leaf
    [bool](Get-CimInstance Win32_Process |
        Where-Object { $_.CommandLine -and $_.CommandLine.Contains($id) })
}

function Remove-OldProfiles {
    if (-not (Test-Path $root)) { return }
    Get-ChildItem $root -Directory |
        Where-Object { $_.CreationTime -lt (Get-Date).AddMinutes(-1) -and -not (Test-ProfileInUse $_.FullName) } |
        ForEach-Object { Remove-Item $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
}

function Start-IsolatedBrowser([string]$name, [string]$address, [bool]$priv) {
    if (-not $browsers.Contains($name)) { throw "$name is not installed." }
    $safe = ConvertTo-SafeUrl $address
    $dir = Join-Path $root ("session-" + [guid]::NewGuid().ToString('N'))
    [void](New-Item -ItemType Directory -Path $dir -Force)

    if (Test-Path (Join-Path (Split-Path $browsers[$name]) 'application.ini')) {
        @(
            'user_pref("browser.shell.checkDefaultBrowser", false);'
            'user_pref("browser.aboutwelcome.enabled", false);'
            'user_pref("datareporting.policy.dataSubmissionPolicyBypassNotification", true);'
        ) | Set-Content (Join-Path $dir 'user.js') -Encoding ASCII
        $mode = if ($priv) { '-private-window' } else { '-new-window' }
        $list = @('-no-remote', '-profile', "`"$dir`"", $mode, "`"$safe`"")
    } else {
        $list = @("--user-data-dir=`"$dir`"", '--no-first-run', '--no-default-browser-check', '--disable-sync', '--new-window')
        if ($priv) { $list += if ($name -eq 'Edge') { '--inprivate' } elseif ($name -like '*Opera*') { '--private' } else { '--incognito' } }
        $list += "`"$safe`""
    }
    Start-Process -FilePath $browsers[$name] -ArgumentList $list
    [pscustomobject]@{ Name = $name; Dir = $dir; Started = Get-Date }
}

Remove-OldProfiles

# User interface
[System.Windows.Forms.Application]::EnableVisualStyles()
$sessions = New-Object System.Collections.ArrayList

$form = New-Object System.Windows.Forms.Form -Property @{
    Text = 'IsoBrowser - isolated session'; ClientSize = '420,235'; StartPosition = 'CenterScreen'
    FormBorderStyle = 'FixedDialog'; MaximizeBox = $false; Font = 'Segoe UI, 10'
}
function Add-Control($type, $props) {
    $c = New-Object "System.Windows.Forms.$type" -Property $props
    $form.Controls.Add($c)
    $c
}
[void](Add-Control Label @{ Text = 'Browser'; Location = '16,18'; AutoSize = $true })
$combo = Add-Control ComboBox @{ Location = '120,15'; Width = 284; DropDownStyle = 'DropDownList' }
$browsers.Keys | ForEach-Object { [void]$combo.Items.Add($_) }
if ($combo.Items.Count) { $combo.SelectedIndex = 0 }
[void](Add-Control Label @{ Text = 'Address'; Location = '16,58'; AutoSize = $true })
$box = Add-Control TextBox @{ Location = '120,55'; Width = 284; Text = 'about:blank' }
$check = Add-Control CheckBox @{ Text = 'Private browsing'; Location = '120,90'; AutoSize = $true }
$button = Add-Control Button @{ Text = 'Open session'; Location = '120,122'; Size = '284,34' }
$status = Add-Control Label @{ Text = 'Active sessions: 0'; Location = '16,170'; AutoSize = $true }
$form.AcceptButton = $button

$button.Add_Click({
    try {
        [void]$sessions.Add((Start-IsolatedBrowser $combo.SelectedItem $box.Text $check.Checked))
        $status.Text = "Active sessions: $($sessions.Count)"
    } catch {
        [void][System.Windows.Forms.MessageBox]::Show("$_", 'IsoBrowser')
    }
})

# Icon (drawn here so that a single file is enough)
$bmp = New-Object System.Drawing.Bitmap 64, 64
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.FillEllipse((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(37, 99, 235))), 2, 2, 60, 60)
$pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 4
$g.DrawEllipse($pen, 14, 14, 36, 36)
$g.DrawEllipse($pen, 24, 14, 16, 36)
$g.DrawLine($pen, 14, 32, 50, 32)
$g.Dispose()
$form.Icon = [System.Drawing.Icon]::FromHandle($bmp.GetHicon())

$link = Add-Control LinkLabel @{ Text = 'Create desktop shortcut'; Location = '245,180'; AutoSize = $true }
$link.Add_LinkClicked({
    try {
        $appDir = Join-Path $env:LocalAppData 'IsoBrowser'
        [void](New-Item -ItemType Directory -Path $appDir -Force)
        $png = New-Object System.IO.MemoryStream
        $bmp.Save($png, [System.Drawing.Imaging.ImageFormat]::Png)
        # ICO container holding one 64x64 PNG image
        $ico = New-Object System.IO.MemoryStream
        $w = New-Object System.IO.BinaryWriter $ico
        $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]1)
        $w.Write([byte]64); $w.Write([byte]64); $w.Write([byte]0); $w.Write([byte]0)
        $w.Write([uint16]1); $w.Write([uint16]32)
        $w.Write([uint32]$png.Length); $w.Write([uint32]22)
        $w.Write($png.ToArray())
        $iconPath = Join-Path $appDir 'IsoBrowser.ico'
        [System.IO.File]::WriteAllBytes($iconPath, $ico.ToArray())

        $self = $env:ISO_SELF.Replace("'", "''")
        $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut(
            (Join-Path ([Environment]::GetFolderPath('Desktop')) 'IsoBrowser.lnk'))
        $lnk.TargetPath = "$env:SystemRoot\System32\conhost.exe"
        $lnk.Arguments = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command `"`$env:ISO_SELF='$self'; & ([scriptblock]::Create((Get-Content -LiteralPath `$env:ISO_SELF -Raw -Encoding UTF8)))`""
        $lnk.IconLocation = "$iconPath,0"
        $lnk.WindowStyle = 7
        $lnk.Save()
        [void][System.Windows.Forms.MessageBox]::Show('Shortcut created on your desktop.', 'IsoBrowser')
    } catch {
        [void][System.Windows.Forms.MessageBox]::Show("$_", 'IsoBrowser')
    }
})

$add = Add-Control LinkLabel @{ Text = 'Add browser...'; Location = '16,205'; AutoSize = $true }
$add.Add_LinkClicked({
    try {
        $dialog = New-Object System.Windows.Forms.OpenFileDialog -Property @{
            Title = 'Select a Chromium or Firefox based browser'; Filter = 'Programs (*.exe)|*.exe'
        }
        if ($dialog.ShowDialog() -ne 'OK') { return }
        $path = $dialog.FileName
        $name = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($path).ProductName
        if (-not $name) { $name = [System.IO.Path]::GetFileNameWithoutExtension($path) }
        $name = $name.Trim()
        if ($browsers.Contains($name) -and $browsers[$name] -ne $path) {
            $name = "$name ($([System.IO.Path]::GetFileNameWithoutExtension($path)))"
        }
        if (-not $browsers.Contains($name)) {
            $browsers[$name] = $path
            $custom[$name] = $path
            [void]$combo.Items.Add($name)
            Save-CustomBrowsers
        }
        $combo.SelectedItem = $name
    } catch {
        [void][System.Windows.Forms.MessageBox]::Show("$_", 'IsoBrowser')
    }
})

$remove = Add-Control LinkLabel @{ Text = 'Remove browser'; Location = '140,205'; AutoSize = $true }
$remove.Add_LinkClicked({
    $name = [string]$combo.SelectedItem
    if (-not $custom.ContainsKey($name)) {
        [void][System.Windows.Forms.MessageBox]::Show('Only browsers you added can be removed.', 'IsoBrowser')
        return
    }
    $custom.Remove($name)
    $browsers.Remove($name)
    $combo.Items.Remove($name)
    if ($combo.Items.Count) { $combo.SelectedIndex = 0 }
    Save-CustomBrowsers
})

# Delete each profile once its browser is closed
$timer = New-Object System.Windows.Forms.Timer -Property @{ Interval = 3000 }
$timer.Add_Tick({
    foreach ($s in @($sessions)) {
        if ((Get-Date) -lt $s.Started.AddSeconds(10) -or (Test-ProfileInUse $s.Dir)) { continue }
        Remove-Item $s.Dir -Recurse -Force -ErrorAction SilentlyContinue
        if (-not (Test-Path $s.Dir)) { $sessions.Remove($s) }
    }
    $status.Text = "Active sessions: $($sessions.Count)"
})
# Theme: modern light blue, rounded corners
function Get-Color([string]$hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }
$bg = Get-Color '#F0F5FC'; $white = Get-Color '#FFFFFF'; $surface = Get-Color '#FFFFFF'
$ink = Get-Color '#334155'; $violet = Get-Color '#1D4ED8'; $pink = Get-Color '#087EA4'; $accent = Get-Color '#0369A1'
$orange = Get-Color '#1D4ED8'; $border = Get-Color '#CBD5E1'; $green = Get-Color '#047857'

function New-RoundPath($x, $y, $w, $h, $r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = 2 * $r
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    $p
}
function New-Gradient($x, $y, $w, $h, $from, $to) {
    New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle $x, $y, $w, $h), $from, $to, ([single]0)
}
function New-ThemeFont($size, $style = 'Regular') { New-Object System.Drawing.Font 'Segoe UI', $size, ([System.Drawing.FontStyle]$style) }

$form.Text = 'IsoBrowser'
$form.ClientSize = '440,394'
$form.BackColor = $bg
$form.ForeColor = $ink
$form.Font = New-ThemeFont 10.5

$labels = @($form.Controls | Where-Object { $_.GetType() -eq [System.Windows.Forms.Label] })
foreach ($l in $labels) {
    if ($l.Text -eq 'Browser') { $l.Location = '26,98'; $l.Font = New-ThemeFont 10 'Bold' }
    if ($l.Text -eq 'Address') { $l.Location = '26,166'; $l.Font = New-ThemeFont 10 'Bold' }
}

# Header and rounded field backgrounds
$titleFont = New-ThemeFont 18 'Bold'; $subFont = New-ThemeFont 9.5
$form.Add_Paint({
    param($s, $e)
    $g = $e.Graphics
    $g.SmoothingMode = 'AntiAlias'
    $g.TextRenderingHint = 'ClearTypeGridFit'
    $g.FillPath((New-Gradient 12 12 416 72 $violet $pink), (New-RoundPath 12 12 416 72 18))
    $pen = New-Object System.Drawing.Pen $white, 2.5
    $g.DrawEllipse($pen, 30, 28, 40, 40)
    $g.DrawEllipse($pen, 41, 28, 18, 40)
    $g.DrawLine($pen, 30, 48, 70, 48)
    $brush = New-Object System.Drawing.SolidBrush $white
    $g.DrawString('IsoBrowser', $titleFont, $brush, 82, 19)
    $g.DrawString('Clean browser sessions for QA', $subFont, $brush, 84, 55)
    foreach ($y in 120, 188) {
        $path = New-RoundPath 24 $y 392 36 10
        $fieldBrush = New-Object System.Drawing.SolidBrush $surface
        $g.FillPath($fieldBrush, $path)
        $fieldBrush.Dispose()
        $g.DrawPath((New-Object System.Drawing.Pen $border, 1.5), $path)
    }
})

$combo.FlatStyle = 'Flat'; $combo.BackColor = $surface; $combo.ForeColor = $ink
$combo.Location = '32,124'; $combo.Width = 376
# hide the square system border
# Keep the native dropdown arrow and focus indicator visible.
$box.BorderStyle = 'None'; $box.BackColor = $surface; $box.ForeColor = $ink
$box.Location = '36,196'; $box.Width = 368
$check.Location = '26,234'; $check.ForeColor = $ink; $check.BackColor = $bg

$button.Location = '24,268'; $button.Size = '392,44'
$button.FlatStyle = 'Flat'; $button.FlatAppearance.BorderSize = 0
$button.Cursor = 'Hand'
$button.Font = New-ThemeFont 12 'Bold'
$state = @{ Hover = $false }
$button.Add_MouseEnter({ $state.Hover = $true; $button.Invalidate() })
$button.Add_MouseLeave({ $state.Hover = $false; $button.Invalidate() })
$button.Add_Paint({
    param($s, $e)
    $g = $e.Graphics
    $g.Clear($bg)
    $g.SmoothingMode = 'AntiAlias'
    $from = if ($state.Hover) { $pink } else { $violet }
    $to = if ($state.Hover) { $orange } else { $pink }
    $g.FillPath((New-Gradient 0 0 392 44 $from $to), (New-RoundPath 0 0 391 43 14))
    if ($button.Focused) { $g.DrawPath((New-Object System.Drawing.Pen $white, 1.5), (New-RoundPath 4 4 383 35 10)) }
    $format = New-Object System.Drawing.StringFormat -Property @{ Alignment = 'Center'; LineAlignment = 'Center' }
    $g.DrawString($button.Text, $button.Font, (New-Object System.Drawing.SolidBrush $white),
        (New-Object System.Drawing.RectangleF 0, 0, 392, 44), $format)
})

foreach ($a in $add, $remove, $link) {
    $a.Font = New-ThemeFont 9.5
    $a.LinkColor = $accent; $a.ActiveLinkColor = $violet; $a.VisitedLinkColor = $accent; $a.LinkBehavior = 'HoverUnderline'
}
$add.Location = '26,324'; $remove.Location = '136,324'; $link.Location = '262,324'

[void](Add-Control Label @{ Location = '24,354'; Size = '392,1'; BackColor = $border })
$status.Location = '26,364'; $status.ForeColor = $ink
$status.Add_TextChanged({ $status.ForeColor = if ($sessions.Count) { $green } else { $ink } })

$timer.Start()
[void]$form.ShowDialog()
$timer.Stop()
