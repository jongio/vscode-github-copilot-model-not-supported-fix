# GitHub Copilot Chat "Model Not Supported" Fix

Automated scripts to fix the "Model Not Supported" error in GitHub Copilot Chat by removing the problematic `x-onbehalf-extension-id` header.

## Quick Start

### Windows (PowerShell)

```powershell
.\fix-copilot-chat.ps1
```

### macOS/Linux (Bash)

```bash
chmod +x fix-copilot-chat.sh
./fix-copilot-chat.sh
```

After running the script, **restart ALL instances of VS Code** (close all windows completely and reopen).

## What Does This Fix?

This fix resolves the "Model Not Supported" error that occurs when using GitHub Copilot Chat. The error is caused by an extra header (`x-onbehalf-extension-id`) that some language model APIs don't support.

## How It Works

The scripts:
1. 🔍 Locate the GitHub Copilot Chat extension
2. 💾 Create a timestamped backup of `extension.js`
3. ✂️ Remove the `x-onbehalf-extension-id` header from the code
4. ✅ Confirm the fix was applied

## Requirements

- **Windows**: PowerShell 5.1 or later (included in Windows 10/11)
- **macOS/Linux**: Bash shell (pre-installed)
- GitHub Copilot Chat extension must be installed in VS Code or VS Code Insiders

## Safety

- ✅ **Automatic backups** with timestamps are created before any changes
- ✅ **Validation** checks ensure the extension exists before modifying
- ✅ **Error handling** with automatic rollback on failure
- ✅ **Non-destructive** - you can restore from backup anytime

## Troubleshooting

### "Extension not found"
Make sure GitHub Copilot Chat is installed in VS Code or VS Code Insiders.

### "Permission denied"
- **Windows**: Run PowerShell as Administrator if needed
- **macOS/Linux**: Use `sudo` if necessary

### "Pattern not found"
The extension might already be fixed or use a different format. The script will create a backup but won't modify the file.

## Important Notes

⚠️ **After Extension Updates**: You'll need to rerun this script after GitHub Copilot Chat updates, as updates will overwrite the fix.

## Manual Fix

If you prefer to apply the fix manually, see [copilot-chat-manual-fix.md](copilot-chat-manual-fix.md) for detailed step-by-step instructions.

## Restoring from Backup

Backups are saved as `extension.js.backup-YYYY-MM-DDTHH-MM-SS` in the same directory as the original file.

To restore:

**Windows:**
```powershell
$extPath = Get-ChildItem "$env:USERPROFILE\.vscode\extensions" -Filter "github.copilot-chat-*" | Select-Object -First 1
$backupFile = Get-ChildItem (Join-Path $extPath.FullName "dist") -Filter "extension.js.backup-*" | Select-Object -Last 1
Copy-Item $backupFile.FullName (Join-Path $extPath.FullName "dist\extension.js")
```

**macOS/Linux:**
```bash
EXT_DIR=$(find ~/.vscode/extensions -maxdepth 1 -name "github.copilot-chat-*" | head -n 1)
BACKUP=$(ls -t "$EXT_DIR/dist/extension.js.backup-"* | head -n 1)
cp "$BACKUP" "$EXT_DIR/dist/extension.js"
```

## License

MIT
