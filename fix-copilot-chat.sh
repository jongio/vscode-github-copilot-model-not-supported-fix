#!/bin/bash
#
# GitHub Copilot Chat Fix
# Removes the x-onbehalf-extension-id header that causes "Model Not Supported" error
#
# Usage: ./fix-copilot-chat.sh
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
GRAY='\033[0;90m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

echo -e "\n${CYAN}=== GitHub Copilot Chat Fix ===${NC}"
echo -e "${YELLOW}This script will modify the GitHub Copilot Chat extension files.${NC}"
echo -e "${YELLOW}A backup will be created automatically.${NC}"
echo -e ""
echo -e "${WHITE}IMPORTANT: You MUST restart ALL instances of VS Code after the fix is applied.${NC}"
echo -e ""

read -p "Do you want to continue? (Y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "\n${GRAY}Operation cancelled by user.${NC}"
    exit 0
fi

echo -e "\n${CYAN}Removing x-onbehalf-extension-id header...${NC}\n"

# Determine the VS Code extensions directories
VSCODE_EXTENSIONS="$HOME/.vscode/extensions"
INSIDERS_EXTENSIONS="$HOME/.vscode-insiders/extensions"

EXTENSIONS_DIRS=()
VSCODE_TYPES=()

if [ -d "$VSCODE_EXTENSIONS" ]; then
    EXTENSIONS_DIRS+=("$VSCODE_EXTENSIONS")
    VSCODE_TYPES+=("VS Code")
    echo -e "${GRAY}Found: VS Code installation${NC}"
fi

if [ -d "$INSIDERS_EXTENSIONS" ]; then
    EXTENSIONS_DIRS+=("$INSIDERS_EXTENSIONS")
    VSCODE_TYPES+=("VS Code Insiders")
    echo -e "${GRAY}Found: VS Code Insiders installation${NC}"
fi

if [ ${#EXTENSIONS_DIRS[@]} -eq 0 ]; then
    echo -e "${RED}ERROR: No VS Code or VS Code Insiders installations found!${NC}"
    echo -e "${YELLOW}Please make sure VS Code or VS Code Insiders is installed.${NC}"
    exit 1
fi

echo ""

# Find and fix the GitHub Copilot Chat extension in all directories
FIXED_COUNT=0
SKIPPED_COUNT=0

for i in "${!EXTENSIONS_DIRS[@]}"; do
    DIR="${EXTENSIONS_DIRS[$i]}"
    TYPE="${VSCODE_TYPES[$i]}"
    
    echo -e "${CYAN}========================================${NC}"
    echo -e "${CYAN}Processing: $TYPE${NC}"
    echo -e "${CYAN}========================================${NC}"
    echo -e "${GRAY}Searching in $TYPE...${NC}"
    
    EXT_DIR=$(find "$DIR" -maxdepth 1 -type d -name "github.copilot-chat-*" 2>/dev/null | sort -r | head -n 1)
    
    if [ -z "$EXT_DIR" ]; then
        echo -e "${GRAY}⊘ GitHub Copilot Chat extension not found in $TYPE${NC}"
        echo ""
        SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
        continue
    fi
    
    EXT_NAME=$(basename "$EXT_DIR")
    echo -e "\n${GREEN}✓ Found extension in $TYPE!${NC}"
    echo -e "${GRAY}  Extension: $EXT_NAME${NC}"
    
    # Locate the extension.js file
    JS_FILE="$EXT_DIR/dist/extension.js"
    
    echo -e "\n${YELLOW}Locating extension files...${NC}"
    if [ ! -f "$JS_FILE" ]; then
        echo -e "${RED}✗ ERROR: extension.js not found at: $JS_FILE${NC}"
        echo ""
        SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
        continue
    fi
    
    echo -e "${GREEN}✓ Found: dist/extension.js${NC}"
    FILE_SIZE=$(du -k "$JS_FILE" | cut -f1)
    echo -e "${GRAY}  File size: ${FILE_SIZE} KB${NC}"
    
    # Create timestamped backup
    TIMESTAMP=$(date +%Y-%m-%dT%H-%M-%S)
    BACKUP_FILE="$JS_FILE.backup-$TIMESTAMP"
    
    echo -e "\n${CYAN}=== Creating Backup ===${NC}"
    echo -e "${YELLOW}Backing up extension.js...${NC}"
    if cp "$JS_FILE" "$BACKUP_FILE"; then
        echo -e "${GREEN}✓ Backup created successfully${NC}"
        echo -e "${GRAY}  Location: dist/extension.js.backup-$TIMESTAMP${NC}"
        BACKUP_SIZE=$(du -k "$BACKUP_FILE" | cut -f1)
        echo -e "${GRAY}  Size: ${BACKUP_SIZE} KB${NC}"
    else
        echo -e "${RED}✗ ERROR: Failed to create backup${NC}"
        echo -e "${YELLOW}  Make sure you have write permissions to the extensions folder.${NC}"
        echo ""
        SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
        continue
    fi
    
    # Check if the pattern exists
    echo -e "\n${CYAN}=== Analyzing Extension ===${NC}"
    echo -e "${YELLOW}Reading extension.js content...${NC}"
    CONTENT_LENGTH=$(wc -c < "$JS_FILE")
    echo -e "${GREEN}✓ File loaded into memory${NC}"
    echo -e "${GRAY}  Content length: ${CONTENT_LENGTH} bytes${NC}"
    
    echo -e "\n${YELLOW}Searching for problematic header pattern...${NC}"
    if ! grep -q ',"x-onbehalf-extension-id":' "$JS_FILE"; then
        echo -e "${YELLOW}✓ Pattern not found - already fixed or not needed${NC}"
        echo -e "${GRAY}  Backup created, but no changes were made.${NC}"
        echo ""
        SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
        continue
    fi
    
    echo -e "${GREEN}✓ Found problematic header pattern${NC}"
    echo -e "${GRAY}  Pattern: 'x-onbehalf-extension-id' header${NC}"
    
    # Apply the fix using sed
    echo -e "\n${CYAN}=== Applying Fix ===${NC}"
    echo -e "${YELLOW}Removing 'x-onbehalf-extension-id' header from code...${NC}"
    
    ORIGINAL_SIZE=$(wc -c < "$JS_FILE")
    
    # Different sed syntax for macOS vs Linux
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        if sed -i '' 's/,"x-onbehalf-extension-id":`${[^}]*}\/${[^}]*}`//g' "$JS_FILE"; then
            FIXED=true
        else
            FIXED=false
        fi
    else
        # Linux
        if sed -i 's/,"x-onbehalf-extension-id":`${[^}]*}\/${[^}]*}`//g' "$JS_FILE"; then
            FIXED=true
        else
            FIXED=false
        fi
    fi
    
    if [ "$FIXED" = true ]; then
        MODIFIED_SIZE=$(wc -c < "$JS_FILE")
        BYTES_REMOVED=$((ORIGINAL_SIZE - MODIFIED_SIZE))
        
        echo -e "${GREEN}✓ Pattern removed from content${NC}"
        echo -e "${GRAY}  Bytes removed: ${BYTES_REMOVED}${NC}"
        
        echo -e "\n${YELLOW}Writing changes to disk...${NC}"
        echo -e "${GREEN}✓ File updated successfully${NC}"
        echo ""
        echo -e "${GREEN}✓✓✓ $TYPE - FIX APPLIED SUCCESSFULLY ✓✓✓${NC}"
        echo ""
        FIXED_COUNT=$((FIXED_COUNT + 1))
    else
        echo -e "\n${RED}✗ ERROR: Failed to apply fix${NC}"
        echo -e "\n${YELLOW}Attempting to restore from backup...${NC}"
        
        if cp "$BACKUP_FILE" "$JS_FILE"; then
            echo -e "${GREEN}✓ Backup restored successfully${NC}"
        else
            echo -e "${RED}✗ ERROR: Failed to restore backup${NC}"
            echo -e "${YELLOW}  Please manually restore from: $BACKUP_FILE${NC}"
        fi
        echo ""
        SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
    fi
done

# Final summary
echo -e "\n${CYAN}========================================${NC}"
echo -e "${CYAN}           FINAL SUMMARY${NC}"
echo -e "${CYAN}========================================${NC}"
echo -e "${WHITE}Installations fixed: $FIXED_COUNT${NC}"
echo -e "${WHITE}Installations skipped: $SKIPPED_COUNT${NC}"

if [ $FIXED_COUNT -eq 0 ]; then
    echo -e "\n${YELLOW}No changes were made.${NC}"
    echo -e "${GRAY}The extension might already be fixed or not installed.${NC}"
    exit 0
fi

echo -e "\n${GREEN}${FIXED_COUNT} VS Code installation(s) have been fixed!${NC}"

echo -e "\n${YELLOW}╔════════════════════════════════════════════════════════╗${NC}"
echo -e "${YELLOW}║                                                        ║${NC}"
echo -e "${YELLOW}║  ⚠️  ACTION REQUIRED - RESTART VS CODE NOW  ⚠️        ║${NC}"
echo -e "${YELLOW}║                                                        ║${NC}"
echo -e "${YELLOW}║  You MUST close ALL VS Code windows for the fix to    ║${NC}"
echo -e "${YELLOW}║  take effect. This includes:                           ║${NC}"
echo -e "${YELLOW}║                                                        ║${NC}"
echo -e "${YELLOW}║  • VS Code (regular)                                   ║${NC}"
echo -e "${YELLOW}║  • VS Code Insiders                                    ║${NC}"
echo -e "${YELLOW}║  • Any remote VS Code instances                        ║${NC}"
echo -e "${YELLOW}║                                                        ║${NC}"
echo -e "${YELLOW}║  Close ALL windows completely, then reopen VS Code.   ║${NC}"
echo -e "${YELLOW}║                                                        ║${NC}"
echo -e "${YELLOW}╚════════════════════════════════════════════════════════╝${NC}"

echo -e "\n${WHITE}After restarting, the Copilot Chat should work without errors.${NC}"

echo -e "\n${CYAN}Note:${NC}"
echo -e "${GRAY}  You'll need to rerun this script after the extension updates.${NC}"

echo -e "\n${CYAN}=== Fix Complete ===${NC}\n"
