$ErrorActionPreference = 'Stop'

Write-Host '=== Fandoq Windows Builder ===' -ForegroundColor Cyan
if (-not $IsWindows -and $env:OS -ne 'Windows_NT') {
    throw 'این اسکریپت باید روی Windows 10/11 اجرا شود.'
}

function Require-Command([string]$Name, [string]$InstallHint) {
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "$Name پیدا نشد. $InstallHint"
    }
}

Require-Command 'cargo' 'Rust را از https://rustup.rs نصب کن، سپس PowerShell را دوباره باز کن.'
Require-Command 'rustc' 'Rust را از https://rustup.rs نصب کن.'

# Ensure the MSVC Rust target is installed.
rustup target add x86_64-pc-windows-msvc

# Tauri CLI v2
$cargoTauri = cargo tauri --version 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host 'Installing Tauri CLI v2...'
    cargo install tauri-cli --version '^2' --locked
    if ($LASTEXITCODE -ne 0) { throw 'نصب Tauri CLI ناموفق بود.' }
}

# Verify the Visual C++ linker is available (run from a VS Developer PowerShell
# or install Visual Studio Build Tools with Desktop development with C++).
if (-not (Get-Command 'cl.exe' -ErrorAction SilentlyContinue)) {
    throw 'کامپایلر MSVC پیدا نشد. Visual Studio Build Tools را با گزینه Desktop development with C++ نصب کن و این فایل را از Developer PowerShell اجرا کن.'
}

Push-Location (Join-Path $PSScriptRoot 'src-tauri')
try {
    cargo tauri build --target x86_64-pc-windows-msvc
    if ($LASTEXITCODE -ne 0) { throw 'ساخت برنامه با خطا متوقف شد.' }
} finally {
    Pop-Location
}

$installer = Join-Path $PSScriptRoot 'src-tauri\target\x86_64-pc-windows-msvc\release\bundle\nsis'
Write-Host "`nBuild complete. Installer location: $installer" -ForegroundColor Green
Get-ChildItem $installer -Filter '*-setup.exe' | Select-Object FullName, Length

