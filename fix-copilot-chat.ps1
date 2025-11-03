#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Fixes the GitHub Copilot Chat "Model Not Supported" error by removing the x-onbehalf-extension-id header.

.DESCRIPTION
    This script locates the GitHub Copilot Chat extension, creates a backup, and removes the problematic header
    from the extension.js file. After running this script, you need to reload VS Code.

.EXAMPLE
    .\fix-copilot-chat.ps1
    Applies the fix to the GitHub Copilot Chat extension.

.NOTES
    Author: GitHub Copilot Chat Fix
    You will need to reapply this fix after the extension updates.
#>

[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"

Write-Host "`n=== GitHub Copilot Chat Fix ===" -ForegroundColor Cyan
Write-Host "This script will modify the GitHub Copilot Chat extension files." -ForegroundColor Yellow
Write-Host "A backup will be created automatically." -ForegroundColor Yellow
Write-Host ""
Write-Host "IMPORTANT: You MUST restart ALL instances of VS Code after the fix is applied." -ForegroundColor White
Write-Host ""

$confirmation = Read-Host "Do you want to continue? (Y/N)"
if ($confirmation -ne 'Y' -and $confirmation -ne 'y') {
    Write-Host "`nOperation cancelled by user." -ForegroundColor Gray
    exit 0
}

Write-Host "`nRemoving x-onbehalf-extension-id header...`n" -ForegroundColor Cyan

# Find VS Code extensions directories
$vscodeExtensions = "$env:USERPROFILE\.vscode\extensions"
$insidersExtensions = "$env:USERPROFILE\.vscode-insiders\extensions"

$extensionsDirs = @()
if (Test-Path $vscodeExtensions) {
    $extensionsDirs += @{Path = $vscodeExtensions; Type = "VS Code"}
    Write-Host "Found: VS Code installation" -ForegroundColor Gray
}
if (Test-Path $insidersExtensions) {
    $extensionsDirs += @{Path = $insidersExtensions; Type = "VS Code Insiders"}
    Write-Host "Found: VS Code Insiders installation" -ForegroundColor Gray
}

if ($extensionsDirs.Count -eq 0) {
    Write-Host "ERROR: No VS Code or VS Code Insiders installations found!" -ForegroundColor Red
    Write-Host "Please make sure VS Code or VS Code Insiders is installed." -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# Find the GitHub Copilot Chat extension in all directories and fix them
$fixedCount = 0
$skippedCount = 0

foreach ($dir in $extensionsDirs) {
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Processing: $($dir.Type)" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Searching in $($dir.Type)..." -ForegroundColor Gray
    
    $extPath = Get-ChildItem $dir.Path -Filter "github.copilot-chat-*" -Directory -ErrorAction SilentlyContinue | 
        Sort-Object Name -Descending | 
        Select-Object -First 1
    
    if (-not $extPath) {
        Write-Host "⊘ GitHub Copilot Chat extension not found in $($dir.Type)" -ForegroundColor Gray
        Write-Host ""
        $skippedCount++
        continue
    }
    
    Write-Host "`n✓ Found extension in $($dir.Type)!" -ForegroundColor Green
    Write-Host "  Extension: $($extPath.Name)" -ForegroundColor Gray
    
    # Locate the extension.js file
    $jsFile = Join-Path $extPath.FullName "dist\extension.js"
    
    Write-Host "`nLocating extension files..." -ForegroundColor Yellow
    if (-not (Test-Path $jsFile)) {
        Write-Host "✗ ERROR: extension.js not found at: $jsFile" -ForegroundColor Red
        Write-Host ""
        $skippedCount++
        continue
    }
    
    Write-Host "✓ Found: dist\extension.js" -ForegroundColor Green
    $fileSize = (Get-Item $jsFile).Length / 1KB
    Write-Host "  File size: $([math]::Round($fileSize, 2)) KB" -ForegroundColor Gray
    
    # Create timestamped backup
    $timestamp = Get-Date -Format 'yyyy-MM-ddTHH-mm-ss'
    $backupFile = "$jsFile.backup-$timestamp"
    
    try {
        Write-Host "`n=== Creating Backup ===" -ForegroundColor Cyan
        Write-Host "Backing up extension.js..." -ForegroundColor Yellow
        Copy-Item $jsFile $backupFile -ErrorAction Stop
        Write-Host "✓ Backup created successfully" -ForegroundColor Green
        Write-Host "  Location: dist\extension.js.backup-$timestamp" -ForegroundColor Gray
        $backupSize = (Get-Item $backupFile).Length / 1KB
        Write-Host "  Size: $([math]::Round($backupSize, 2)) KB" -ForegroundColor Gray
    } catch {
        Write-Host "✗ ERROR: Failed to create backup: $_" -ForegroundColor Red
        Write-Host "  Make sure you have write permissions to the extensions folder." -ForegroundColor Yellow
        Write-Host ""
        $skippedCount++
        continue
    }
    
    # Read the file content
    try {
        Write-Host "`n=== Analyzing Extension ===" -ForegroundColor Cyan
        Write-Host "Reading extension.js content..." -ForegroundColor Yellow
        $content = Get-Content $jsFile -Raw -ErrorAction Stop
        Write-Host "✓ File loaded into memory" -ForegroundColor Green
        Write-Host "  Content length: $($content.Length) characters" -ForegroundColor Gray
    } catch {
        Write-Host "✗ ERROR: Failed to read file: $_" -ForegroundColor Red
        Write-Host ""
        $skippedCount++
        continue
    }
    
    # Check if the pattern exists
    Write-Host "`nSearching for problematic header pattern..." -ForegroundColor Yellow
    $pattern = ',"x-onbehalf-extension-id":`\$\{[^}]+\}/\$\{[^}]+\}`'
    if ($content -notmatch $pattern) {
        Write-Host "✓ Pattern not found - already fixed or not needed" -ForegroundColor Yellow
        Write-Host "  Backup created, but no changes were made." -ForegroundColor Gray
        Write-Host ""
        $skippedCount++
        continue
    }
    
    Write-Host "✓ Found problematic header pattern" -ForegroundColor Green
    Write-Host "  Pattern: 'x-onbehalf-extension-id' header" -ForegroundColor Gray
    
    # Apply the fix
    try {
        Write-Host "`n=== Applying Fix ===" -ForegroundColor Cyan
        Write-Host "Removing 'x-onbehalf-extension-id' header from code..." -ForegroundColor Yellow
        $modifiedContent = $content -replace $pattern, ''
        
        $originalLength = $content.Length
        $modifiedLength = $modifiedContent.Length
        $bytesRemoved = $originalLength - $modifiedLength
        
        Write-Host "✓ Pattern removed from content" -ForegroundColor Green
        Write-Host "  Bytes removed: $bytesRemoved" -ForegroundColor Gray
        
        # Write the modified content back
        Write-Host "`nWriting changes to disk..." -ForegroundColor Yellow
        Set-Content $jsFile $modifiedContent -NoNewline -ErrorAction Stop
        
        Write-Host "✓ File updated successfully" -ForegroundColor Green
        Write-Host ""
        Write-Host "✓✓✓ $($dir.Type) - FIX APPLIED SUCCESSFULLY ✓✓✓" -ForegroundColor Green
        Write-Host ""
        $fixedCount++
        
    } catch {
        Write-Host "`n✗ ERROR: Failed to write changes" -ForegroundColor Red
        Write-Host "  Error: $_" -ForegroundColor Gray
        Write-Host "`nAttempting to restore from backup..." -ForegroundColor Yellow
        
        try {
            Copy-Item $backupFile $jsFile -Force
            Write-Host "✓ Backup restored successfully" -ForegroundColor Green
        } catch {
            Write-Host "✗ ERROR: Failed to restore backup" -ForegroundColor Red
            Write-Host "  Please manually restore from: $backupFile" -ForegroundColor Yellow
        }
        Write-Host ""
        $skippedCount++
    }
}

# Final summary
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "           FINAL SUMMARY" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Installations fixed: $fixedCount" -ForegroundColor White
Write-Host "Installations skipped: $skippedCount" -ForegroundColor White

if ($fixedCount -eq 0) {
    Write-Host "`nNo changes were made." -ForegroundColor Yellow
    Write-Host "The extension might already be fixed or not installed." -ForegroundColor Gray
    exit 0
}

Write-Host "`n${fixedCount} VS Code installation(s) have been fixed!" -ForegroundColor Green

Write-Host "`n╔════════════════════════════════════════════════════════╗" -ForegroundColor Yellow
Write-Host "║                                                        ║" -ForegroundColor Yellow
Write-Host "║  ⚠️  ACTION REQUIRED - RESTART VS CODE NOW  ⚠️        ║" -ForegroundColor Yellow
Write-Host "║                                                        ║" -ForegroundColor Yellow
Write-Host "║  You MUST close ALL VS Code windows for the fix to    ║" -ForegroundColor Yellow
Write-Host "║  take effect. This includes:                           ║" -ForegroundColor Yellow
Write-Host "║                                                        ║" -ForegroundColor Yellow
Write-Host "║  • VS Code (regular)                                   ║" -ForegroundColor Yellow
Write-Host "║  • VS Code Insiders                                    ║" -ForegroundColor Yellow
Write-Host "║  • Any remote VS Code instances                        ║" -ForegroundColor Yellow
Write-Host "║                                                        ║" -ForegroundColor Yellow
Write-Host "║  Close ALL windows completely, then reopen VS Code.   ║" -ForegroundColor Yellow
Write-Host "║                                                        ║" -ForegroundColor Yellow
Write-Host "╚════════════════════════════════════════════════════════╝" -ForegroundColor Yellow

Write-Host "`nAfter restarting, the Copilot Chat should work without errors." -ForegroundColor White

Write-Host "`nNote:" -ForegroundColor Cyan
Write-Host "  You'll need to rerun this script after the extension updates." -ForegroundColor Gray

Write-Host "`n=== Fix Complete ===" -ForegroundColor Cyan
