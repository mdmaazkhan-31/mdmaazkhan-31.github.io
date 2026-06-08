Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force
Clear-Host

# ----------------------------
# Author Signature Header
# ----------------------------
Write-Host "========================================================" -ForegroundColor DarkGray
Write-Host "          Enhanced and Modified by MD Maaz Khan         " -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor DarkGray
Write-Host ""

# ----------------------------
# Security Authentication & Decryption
# ----------------------------
Write-Host "🔒 IT Automation - Restricted Access" -ForegroundColor White
$securePass = Read-Host "Enter Authorization Password" -AsSecureString

# Safely convert SecureString to plain text in memory for hashing and decryption
$bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePass)
$plainText = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
[System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)

# Hash the input
$sha256 = [System.Security.Cryptography.SHA256]::Create()
$inputHashBytes = $sha256.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($plainText))
$inputHash = [System.BitConverter]::ToString($inputHashBytes).Replace("-", "").ToLower()

# Your authorized SHA-256 hash
$authorizedHash = "f23576e3339d19b081998e9ae855f6e99de3cca09403189f50b7c0f1ecfe962a"

if ($inputHash -ne $authorizedHash) {
    Write-Host "`n❌ Authentication Failed. Access Denied." -ForegroundColor Red
    Start-Sleep -Seconds 3
    exit
}

# Your AES-256 Encrypted Azure Storage Key
$encryptedAzureKey = "76492d1116743f0423413b16050a5345MgB8AFIATQBSAGMAcAByACsATwBWAEwANwBaAGwAWABEAFQAQwBWAEQASwBqAFEAPQA9AHwAZAA1ADcAZAA0AGEAMQBlADcAYgBhAGEAMgA3ADMAOQBmADQAYQAyADEANwA5ADUAZAA0ADIAMwBmADcAZgBmADEAZgA0AGMAYgBkADAANwBjADcANgA3ADMANQBhAGYAZgAzADEAYgBjADYAMwA2AGMANwAzAGQANAA0ADcAYQA2ADcAYgBiAGUAMAA2AGIANgAzAGIANQA2AGUAYQA0ADUAYQBjADIAMwBmADYAMABlADYANABmADUAZAA2AGQAOAAyADgAOQAzADkAZABhAGMAZgAwAGIAZQBhAGQAYgBlAGIAMgBhADMAZQAxAGQAMgA3AGIAMgBmADgAMgA3ADUAYgAzADYAZAA0AGMAMgAxADUANwA1ADgAYQA0AGIANgBkADkAOQA4AGYAYgAzAGYAYgBmADYANABjAGIAZgBhADIANAAxAGMANQA3ADMAMABkAGYANwBhADEANgAyADIANwBhADAAMwA5ADUAYwAzADgAYgA5ADQANABkAGMAMABiAGIAZQA3ADMAOQAyADcAZABkAGMAMQA3ADAAMABmAGMAOQBmAGMAMAA1ADEAMgBiAGIANgAzAGQANgAwADYAYgA4ADcAOQBlAGEANwBiADIAZgBmAGMAZAAyADEAMAAxADMAZAAzADAAZQA1ADkAOQBhADMAYwA5AGUAOAA1ADkAYgBlADEANgAxADkAZgAyAGEAZABmADcANQAyAGIAMQAxADIANQA5ADkANAA1ADQAOAA1ADkAYgA5ADgAYwBlADAANAA2ADUAYQBlADAAMgBkAGMAMAAxAGYAMABmADEAZQA1ADkAMQA1ADgAOQAzAGIAZABiADAAYwA0ADEANQA2ADYANQA2AGUAMwAxAGEANQA2AGQAMgBiADYAMgAyADAANwBiADQAZgA5ADgAOQBiAGYAZAA1ADUANABlADMAYwAyAGQAOAAwADYAZgBjAGQANABiAGYAYgBkADQAZAA1AGIAZAA0ADUAMwBkAGYAYgBhADkAYQA3ADIA"

# Attempt to decrypt the Azure Key using the validated password
try {
    $decryptedSecureString = ConvertTo-SecureString $encryptedAzureKey -Key $inputHashBytes -ErrorAction Stop
    $bstrKey = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($decryptedSecureString)
    $realAzureKey = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstrKey)
    [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstrKey)
    
    Write-Host "`n✅ Authentication Successful. Initializing deployment...`n" -ForegroundColor Green
} catch {
    Write-Host "`n❌ Decryption Failed. Key Payload Corrupted." -ForegroundColor Red
    Start-Sleep -Seconds 3
    exit
}

# Clear plaintext password from memory
$plainText = $null

# ----------------------------
# Prerequisite Module Check
# ----------------------------

if (-not (Get-PackageProvider -Name NuGet -ListAvailable -ErrorAction SilentlyContinue)) {
    Write-Host "Installing NuGet provider silently..." -ForegroundColor Cyan
    Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Scope CurrentUser | Out-Null
}

Set-PSRepository -Name "PSGallery" -InstallationPolicy Trusted -ErrorAction SilentlyContinue

function Ensure-Module {
    param (
        [string]$ModuleName,
        [switch]$IsScript
    )
    if ($IsScript) {
        if (-not (Get-Command "Get-WindowsAutopilotInfo" -ErrorAction SilentlyContinue)) {
            Write-Host "Installing script: $ModuleName..." -ForegroundColor Cyan
            Install-Script -Name $ModuleName -Force -Scope CurrentUser | Out-Null
        }
    } else {
        if (-not (Get-Module -ListAvailable -Name $ModuleName)) {
            Write-Host "Installing module: $ModuleName..." -ForegroundColor Cyan
            Install-Module -Name $ModuleName -Force -AllowClobber -Scope CurrentUser | Out-Null
        }
    }
}

Ensure-Module -ModuleName 'Az.Storage' 
Ensure-Module -ModuleName 'Get-WindowsAutopilotInfo' -IsScript
 
# ----------------------------
# Setup Directories and Paths
# ----------------------------
$tempPath = "C:\temp"
if (-not (Test-Path $tempPath)) {
    New-Item -Path $tempPath -ItemType Directory -Force | Out-Null
}
 
$serial = (Get-WmiObject -Class Win32_BIOS).SerialNumber
$csvPath = Join-Path -Path $tempPath -ChildPath "$serial.csv"
 
Write-Host "Collecting Hardware Hash..." -ForegroundColor Cyan
Get-WindowsAutopilotInfo -OutputFile $csvPath | Out-Null
 
# ----------------------------
# Group Tag Selection (Automated)
# ----------------------------
$groupTagValue = "HCL"
Write-Host "Automatically applying Group Tag: $groupTagValue" -ForegroundColor Cyan
 
# ----------------------------
# Update CSV with Group Tag
# ----------------------------
$csv = Import-Csv -Path $csvPath
$updatedCsv = foreach ($row in $csv) {
    [PSCustomObject]@{
        'Device Serial Number' = $row.'Device Serial Number'
        'Windows Product ID'   = $row.'Windows Product ID'
        'Hardware Hash'        = $row.'Hardware Hash'
        'Group Tag'            = $groupTagValue
    }
}
 
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllLines(
    $csvPath,
    ($updatedCsv | ConvertTo-Csv -NoTypeInformation),
    $utf8NoBom
)
 
# ----------------------------
# Upload with Validation & Retry
# ----------------------------
function Upload-AzureBlob {
    param (
        [string]$FilePath,
        [string]$StorageAccountName,
        [string]$StorageAccountKey,
        [string]$ContainerName
    )
    
    try {
        Write-Host "`nInitiating upload to Azure..." -ForegroundColor Cyan
        $context = New-AzStorageContext -StorageAccountName $StorageAccountName -StorageAccountKey $StorageAccountKey
        
        Set-AzStorageBlobContent -File $FilePath -Container $ContainerName -Blob ([System.IO.Path]::GetFileName($FilePath)) -Context $context -Force -ErrorAction Stop | Out-Null
        
        Write-Host "✅ Upload complete to '$ContainerName' in storage account '$StorageAccountName'." -ForegroundColor Green
        return $true
    } catch {
        Write-Host "❌ Upload Failed!" -ForegroundColor Red
        Write-Host "Error Details: $($_.Exception.Message)" -ForegroundColor Red
        return $false
    }
}

$uploadSuccess = $false

do {
    $uploadSuccess = Upload-AzureBlob -FilePath $csvPath `
        -StorageAccountName "pearsonwvdblob" `
        -StorageAccountKey $realAzureKey `
        -ContainerName "3rd-party-vendor-hashfiles"

    if (-not $uploadSuccess) {
        Write-Host "`n⚠️ Warning: Hash was NOT registered." -ForegroundColor Yellow
        $retryResponse = Read-Host "Press 'R' to try uploading again, or any other key to abort"
        
        if ($retryResponse -notmatch '(?i)^R$') {
            Write-Host "Operation aborted by user. The device will NOT be reset." -ForegroundColor DarkYellow
            $realAzureKey = $null # Scrub memory on abort
            exit
        }
    }
} until ($uploadSuccess)

# SECURE MEMORY CLEANUP: Erase the plaintext Azure Key immediately after successful upload
$realAzureKey = $null

# ----------------------------
# Final Factory Reset (Multi-Layer Fallback)
# ----------------------------
Write-Host "`n✅ Hash registration verified. It may take up to one hour for the hash file to be imported into the Pearson Intune tenant." -ForegroundColor Green

# ----------------------------
# Author Signature Footer
# ----------------------------
Write-Host ""
Write-Host "========================================================" -ForegroundColor DarkGray
Write-Host "          Enhanced and Modified by MD Maaz Khan         " -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor DarkGray
Write-Host ""

Write-Host "Initiating factory reset sequence in 5 seconds..." -ForegroundColor Cyan
Start-Sleep -Seconds 5

$resetTriggered = $false

# LAYER 1: WMI Remote Wipe
try {
    $namespace = "root\cimv2\mdm\dmmap"
    $class = "MDM_RemoteWipe"
    $instance = Get-CimInstance -Namespace $namespace -ClassName $class -Filter "ParentID='./Vendor/MSFT' and InstanceID='RemoteWipe'" -ErrorAction Stop
    
    if ($instance) {
        Invoke-CimMethod -InputObject $instance -MethodName doWipeMethod -ErrorAction Stop | Out-Null
        $resetTriggered = $true
    }
} catch {
}

# LAYER 2: systemreset.exe
if (-not $resetTriggered) {
    $systemResetPath = "$env:windir\System32\systemreset.exe"
    $sysNativePath = "$env:windir\sysnative\systemreset.exe"

    try {
        if (Test-Path $systemResetPath) {
            & $systemResetPath -factoryreset
            $resetTriggered = $true
        } elseif (Test-Path $sysNativePath) {
            & $sysNativePath -factoryreset
            $resetTriggered = $true
        }
    } catch {
    }
}

# LAYER 3: Manual Fallback
if (-not $resetTriggered) {
    Write-Host "`n❌ Automated reset methods are not supported on this specific OS build." -ForegroundColor Red
    Write-Host "To trigger the reset manually, please type the following command and press Enter:`n" -ForegroundColor Yellow
    Write-Host "start ms-settings:recovery" -ForegroundColor White
}