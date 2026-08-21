Set-StrictMode -Version Latest

<#
.SYNOPSIS
    Bootstraps the dbachecks environment for Jupyter Notebooks.
    
.DESCRIPTION
    Implements the environment contract by resolving the dbachecks module location.
    Supports two modes:
    1. Development Mode: Uses DBACHECKS_REPO_ROOT to find a local/vendored manifest.
    2. Runtime Mode: Validates that the module is available in the standard PSModulePath.
#>

# 1. Initialize internal state
$script:DbachecksRepoRoot = $null
$script:DbachecksModulePath = $null

$repoRootEnv = $env:DBACHECKS_REPO_ROOT

# 2. MODE: Development (Explicit Root Provided)
if (-not [string]::IsNullOrWhiteSpace($repoRootEnv)) {
    try {
        $resolvedRepoRoot = (Resolve-Path -LiteralPath $repoRootEnv).Path
        $manifestPath = Join-Path -Path $resolvedRepoRoot -ChildPath "dbachecks.psd1"

        if (Test-Path -LiteralPath $manifestPath) {
            $script:DbachecksRepoRoot = $resolvedRepoRoot
            $script:DbachecksModulePath = $manifestPath
            
            Import-Module -Name $manifestPath -Force -Verbose
            Write-Host "[init_environment] SUCCESS: Loaded module from development path: $manifestPath" -ForegroundColor Green
            return
        } else {
            throw "Development mode enabled via DBACHECKS_REPO_ROOT, but manifest not found at: $manifestPath"
        }
    }
    catch {
        throw "Development mode error: $($_.Exception.Message). Please ensure DBACHECKS_REPO_ROOT points to a valid repository root containing dbachecks.psd1."
    }
}

# 3. MODE: Runtime (Module expected in standard PSModulePath)
Write-Host "[init_environment] No DBACHECKS_REPO_ROOT detected. Switching to Runtime/Container mode..." -ForegroundColor Cyan

if (Get-Module -ListAvailable -Name dbachecks) {
    $module = Get-Module -ListAvailable -Name dbachecks | Select-Object -First 1
    $script:DbachecksModulePath = $module.ModuleBase
    $script:DbachecksRepoRoot = Split-Path -Parent $script:DbachecksModulePath
    
    Import-Module -Name dbachecks -Force -Verbose
    Write-Host "[init_environment] SUCCESS: Loaded module from system path: $($script:DbachecksModulePath)" -ForegroundColor Green
} else {
    throw "CRITICAL: dbachecks module not found in DBACHECKS_REPO_ROOT nor in system PSModulePath. " +
          "If running in a container, ensure the module is installed. " +
          "If developing locally, set the DBACHECKS_REPO_ROOT environment variable."
}
