#!/usr/bin/env bash
set -euo pipefail

# Optional helper script for macOS: change Bundle Identifier prefix quickly if needed
# Usage: ./scripts/configure_signing.sh com.yourname.widgetvocab [TEAM_ID]

NEW_BUNDLE_ID="${1:-}"
TEAM_ID="${2:-}"

if [[ -z "$NEW_BUNDLE_ID" ]]; then
  echo "用法: ./scripts/configure_signing.sh <新的BundleID> [選填: Apple Team ID]"
  echo "範例: ./scripts/configure_signing.sh com.myname.widgetvocab"
  exit 1
fi

PBX="WidgetVocab.xcodeproj/project.pbxproj"
python3 - "$PBX" "$NEW_BUNDLE_ID" "$TEAM_ID" <<'EOF'
import sys
from pathlib import Path

pbx_path, new_id, team_id = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
text = pbx_path.read_text(encoding="utf-8")
text = text.replace("com.shuweichou.widgetvocab.widgets", f"{new_id}.widgets")
text = text.replace("com.shuweichou.widgetvocab", new_id)

if team_id:
    import re
    if "DEVELOPMENT_TEAM =" in text:
        text = re.sub(r'DEVELOPMENT_TEAM = [^;]*;', f'DEVELOPMENT_TEAM = {team_id};', text)
    else:
        text = text.replace("CODE_SIGN_STYLE = Automatic;", f"CODE_SIGN_STYLE = Automatic;\n\t\t\t\tDEVELOPMENT_TEAM = {team_id};")

pbx_path.write_text(text, encoding="utf-8")
print(f"已更新 Bundle ID 為 {new_id} 與 {new_id}.widgets")
if team_id:
    print(f"已設定 DEVELOPMENT_TEAM = {team_id}")
EOF
