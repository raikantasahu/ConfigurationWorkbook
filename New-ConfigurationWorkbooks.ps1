<#
.SYNOPSIS
    Write the configuration workbooks of a list of ItemTypes.

.DESCRIPTION
    Read a list of ItemTypes and output folders from a .psd1 file, and run
    ConfigWorkbook once for each ItemType. Each workbook is written to
    "<ItemTypeName> Configuration Workbook.xlsx" in its output folder.

    The login details come from a .psd1 file with Url, Database, User and
    Password, in the format of InnovatorConnection.psd1 of RSA.Scripts. If the
    file has no password, the script asks for it one time.

    A failure for one ItemType does not stop the script. At the end, the
    script shows the result for each ItemType.

.PARAMETER ConfigFile
    The .psd1 file with the list of workbooks. Default:
    data\Workbooks.psd1. See data\Workbooks.example.psd1.

.PARAMETER ConnectionFile
    The .psd1 file with the login details. Default:
    data\InnovatorConnection.psd1. See data\InnovatorConnection.example.psd1.

.EXAMPLE
    .\New-ConfigurationWorkbooks.ps1

.EXAMPLE
    .\New-ConfigurationWorkbooks.ps1 -ConnectionFile ..\RSA.Scripts\DataTransformation\scripts\InnovatorConnection.psd1

.NOTES
    Exit codes: 0 when all workbooks were written, 1 when one or more failed,
    2 when a settings file is missing or not valid, or the build failed.
#>
[CmdletBinding()]
param(
    [string]$ConfigFile = (Join-Path $PSScriptRoot 'data\Workbooks.psd1'),
    [string]$ConnectionFile = (Join-Path $PSScriptRoot 'data\InnovatorConnection.psd1')
)

$ErrorActionPreference = 'Stop'

function Read-SettingsFile {
    <#
    .SYNOPSIS
        Read a .psd1 file. Throw when it does not exist.
    #>
    param([string]$Path, [string]$ExampleName)

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "The file '$Path' does not exist. Make it from $ExampleName."
    }
    return Import-PowerShellDataFile -LiteralPath $Path
}

function Read-Connection {
    <#
    .SYNOPSIS
        Read Url, Database, User and Password. Throw when a value other than
        Password is missing.
    #>
    param([string]$Path)

    $settings = Read-SettingsFile -Path $Path -ExampleName 'data\InnovatorConnection.example.psd1'
    $missing = @('Url', 'Database', 'User' | Where-Object { -not $settings[$_] })
    if ($missing.Count -gt 0) {
        throw "The file '$Path' has no value for: $($missing -join ', ')."
    }
    return $settings
}

function Read-WorkbookList {
    <#
    .SYNOPSIS
        Read the Workbooks list. A relative OutputDirectory is relative to
        the folder of the file. Throw when an entry is not complete.
    #>
    param([string]$Path)

    $settings = Read-SettingsFile -Path $Path -ExampleName 'data\Workbooks.example.psd1'
    $entries = @($settings.Workbooks)
    if ($entries.Count -eq 0) {
        throw "The file '$Path' has no Workbooks."
    }

    $folder = Split-Path -Parent (Resolve-Path -LiteralPath $Path).ProviderPath
    $number = 0
    foreach ($entry in $entries) {
        $number++
        if (-not ($entry -is [hashtable]) -or -not $entry.ItemTypeName -or -not $entry.OutputDirectory) {
            throw "Workbook $number in '$Path' must have ItemTypeName and OutputDirectory."
        }
        $directory = $entry.OutputDirectory
        if (-not [IO.Path]::IsPathRooted($directory)) {
            $directory = Join-Path $folder $directory
        }
        [PSCustomObject]@{
            ItemTypeName    = [string]$entry.ItemTypeName
            OutputDirectory = [IO.Path]::GetFullPath($directory)
        }
    }
}

function Read-Password {
    <#
    .SYNOPSIS
        Ask for the password, with masked input.
    #>
    param([string]$User)

    $secure = Read-Host -Prompt "Password for $User" -AsSecureString
    $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }
}

try {
    $connection = Read-Connection -Path $ConnectionFile
    $workbooks = @(Read-WorkbookList -Path $ConfigFile)
}
catch {
    Write-Host "error: $($_.Exception.Message)" -ForegroundColor Red
    exit 2
}

$exe = Join-Path $PSScriptRoot 'bin\Debug\net10.0\ConfigWorkbook.exe'
if (-not (Test-Path -LiteralPath $exe)) {
    Write-Host 'Building ConfigWorkbook...'
    dotnet build (Join-Path $PSScriptRoot 'ConfigWorkbook.csproj') -v q --nologo
    if ($LASTEXITCODE -ne 0) { exit 2 }
}

$password = $connection.Password
if (-not $password) {
    $password = Read-Password -User $connection.User
}

$results = foreach ($workbook in $workbooks) {
    $output = Join-Path $workbook.OutputDirectory "$($workbook.ItemTypeName) Configuration Workbook.xlsx"
    Write-Host ''
    Write-Host "=== $($workbook.ItemTypeName) -> $output" -ForegroundColor Cyan

    $code = 2
    try {
        if (-not (Test-Path -LiteralPath $workbook.OutputDirectory)) {
            New-Item -ItemType Directory -Path $workbook.OutputDirectory -Force | Out-Null
        }
        # ConfigWorkbook reads the password from standard input when the input
        # is redirected. So the password is not on the command line.
        $password | & $exe -u $connection.Url -d $connection.Database -n $connection.User `
            -t $workbook.ItemTypeName -o $output | Out-Host
        $code = $LASTEXITCODE
    }
    catch {
        Write-Host "error: $($_.Exception.Message)" -ForegroundColor Red
    }

    [PSCustomObject]@{
        ItemTypeName = $workbook.ItemTypeName
        Result       = if ($code -eq 0) { 'Written' } else { "Failed (exit code $code)" }
        Output       = $output
    }
}

Write-Host ''
$results | Format-Table -AutoSize -Wrap | Out-Host

$failed = @($results | Where-Object { $_.Result -ne 'Written' }).Count
Write-Host "$($results.Count - $failed) of $($results.Count) workbooks written."
if ($failed -gt 0) { exit 1 }
exit 0
