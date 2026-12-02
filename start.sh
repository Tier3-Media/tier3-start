#!/bin/bash
# Tier3 Media: first-time setup for Claude (macOS, Windows with Git Bash, Linux).
# Claude runs this for the teammate. It needs no Homebrew, no shell edits and no typing in Terminal.
# It installs the GitHub tool, signs in through the browser, installs the Tier3 kit and downloads the
# client brains. Every line that starts with "SAY:" is what Claude tells the person, word for word.
# Lines that start with "STATUS:" are for Claude. Safe to run again: finished steps are skipped.
#
# Exit codes: 0 ready, 10 waiting for the Apple developer tools install, 11 waiting for Python (Windows),
#             20 no access to Tier3-Media yet, 30 something failed (the line before says what).

ORG="Tier3-Media"
KIT="tier3-claude-kit"
BRAINS="tier3-client-brains"
BRAINS_DIR="$HOME/Tier3-Client-Brains"
BIN="$HOME/.local/bin"
export PATH="$BIN:$HOME/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

fail() { echo "STATUS: FAILED: $1"; exit 30; }

case "$(uname -s)" in
  Darwin) OS=mac ;;
  MINGW*|MSYS*|CYGWIN*) OS=win ;;
  *) OS=linux ;;
esac
PASTE_KEY="Ctrl+V"; [ "$OS" = mac ] && PASTE_KEY="Cmd+V"
echo "STATUS: system $OS"

# Open a web page in their browser. Returns 1 when there is no browser to open (cloud machines).
open_url() {
  case "$OS" in
    mac) open "$1" >/dev/null 2>&1 ;;
    win) cmd.exe //c start "" "$1" >/dev/null 2>&1 || explorer.exe "$1" >/dev/null 2>&1 ;;
    *) { command -v xdg-open >/dev/null 2>&1 && xdg-open "$1" >/dev/null 2>&1; } ;;
  esac
}
# Copy text to the clipboard. Returns 1 when there is no clipboard.
copy_text() {
  case "$OS" in
    mac) printf %s "$1" | pbcopy ;;
    win) printf %s "$1" | clip.exe ;;
    *) if command -v wl-copy >/dev/null 2>&1; then printf %s "$1" | wl-copy
       elif command -v xclip >/dev/null 2>&1; then printf %s "$1" | xclip -selection clipboard
       else return 1; fi ;;
  esac
}
sha256() { if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1"; else sha256sum "$1"; fi | cut -d' ' -f1; }
# A real Python 3 (the Windows Store placeholder that only opens the Store does not count).
find_python() {
  for c in python3 python py; do
    if command -v "$c" >/dev/null 2>&1; then
      if [ "$c" = py ]; then out="$(py -3 -c 'import sys;print(sys.version_info[0])' 2>/dev/null)"
      else out="$("$c" -c 'import sys;print(sys.version_info[0])' 2>/dev/null)"; fi
      [ "$(printf %s "$out" | tr -d '[:space:]')" = 3 ] && { echo "$c"; return 0; }
    fi
  done
  return 1
}

# 1. The basics: git (for the kit and the client brains) and Python 3 (Tier3's safety checks run on it).
case "$OS" in
  mac)
    if ! xcode-select -p >/dev/null 2>&1 || ! /usr/bin/git --version >/dev/null 2>&1; then
      xcode-select --install >/dev/null 2>&1
      echo "SAY: A small Apple window just opened. Click Install, then Agree. It takes about 5 minutes. Tell me when it says the software was installed."
      echo "STATUS: WAITING_DEVELOPER_TOOLS (run this script again after they say done)"
      exit 10
    fi ;;
  win)
    command -v git >/dev/null 2>&1 || fail "git is missing; run start.ps1 from the same place first, it installs Git for Windows"
    # Tier3's checks call "python3". The Microsoft Store Python provides exactly that, with no admin rights.
    if ! python3 -c 'import sys' >/dev/null 2>&1; then
      open_url "ms-windows-store://pdp/?productid=9NCVDN91XZQP" || open_url "https://apps.microsoft.com/detail/9NCVDN91XZQP"
      echo "SAY: The Microsoft Store just opened on Python 3.12, which Claude needs for Tier3's safety checks. Click Get (or Install), wait until it says installed, then tell me done."
      echo "STATUS: WAITING_PYTHON (run this script again after they say done)"
      exit 11
    fi ;;
  linux)
    command -v git >/dev/null 2>&1 || fail "git is missing on this machine"
    python3 -c 'import sys' >/dev/null 2>&1 || fail "python3 is missing on this machine" ;;
esac
echo "STATUS: basics OK (git, python3)"

# 2. GitHub tool (gh), from GitHub's own release, checksum checked. Kept in ~/.local/bin.
GH="$(command -v gh)"
[ -z "$GH" ] && [ -x "$BIN/gh" ] && GH="$BIN/gh"
[ -z "$GH" ] && [ -x "$BIN/gh.exe" ] && GH="$BIN/gh.exe"
if [ -z "$GH" ]; then
  mkdir -p "$BIN" "$HOME/.local/share/tier3" || fail "could not create $BIN"
  case "$(uname -m)" in arm64|aarch64) ARCH=arm64 ;; *) ARCH=amd64 ;; esac
  TAG="$(curl -fsSL https://api.github.com/repos/cli/cli/releases/latest | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -1)"
  [ -n "$TAG" ] || fail "could not reach GitHub to download the GitHub tool"
  V="${TAG#v}"; TMP="$(mktemp -d)"
  case "$OS" in
    mac) Z="gh_${V}_macOS_${ARCH}.zip" ;;
    win) Z="gh_${V}_windows_${ARCH}.zip" ;;
    *) Z="gh_${V}_linux_${ARCH}.tar.gz" ;;
  esac
  curl -fsSL -o "$TMP/$Z" "https://github.com/cli/cli/releases/download/$TAG/$Z" || fail "download of $Z failed"
  curl -fsSL -o "$TMP/sums" "https://github.com/cli/cli/releases/download/$TAG/gh_${V}_checksums.txt" || fail "checksum download failed"
  WANT="$(grep " $Z\$" "$TMP/sums" | cut -d' ' -f1)"
  GOT="$(sha256 "$TMP/$Z")"
  [ -n "$WANT" ] && [ "$WANT" = "$GOT" ] || fail "the GitHub tool download did not match GitHub's checksum, nothing installed"
  DEST="$HOME/.local/share/tier3/gh"; rm -rf "$DEST"; mkdir -p "$TMP/x"
  case "$OS" in
    mac) (cd "$TMP/x" && /usr/bin/unzip -q "../$Z") && mv "$TMP/x/gh_${V}_macOS_${ARCH}" "$DEST" || fail "install failed" ;;
    win) if command -v unzip >/dev/null 2>&1; then (cd "$TMP/x" && unzip -q "../$Z")
         else powershell.exe -NoProfile -Command "Expand-Archive -Force -LiteralPath '$(cygpath -w "$TMP/$Z")' -DestinationPath '$(cygpath -w "$TMP/x")'" >/dev/null; fi
         [ -f "$TMP/x/bin/gh.exe" ] && mv "$TMP/x" "$DEST" || fail "install failed" ;;
    *) tar -xzf "$TMP/$Z" -C "$TMP/x" && mv "$TMP/x/gh_${V}_linux_${ARCH}" "$DEST" || fail "install failed" ;;
  esac
  rm -rf "$TMP"
  # Windows has no reliable symlinks without admin rights, so use the file in place there.
  if [ "$OS" = win ]; then GH="$DEST/bin/gh.exe"; cp -f "$GH" "$BIN/gh.exe" 2>/dev/null && GH="$BIN/gh.exe"
  else ln -sf "$DEST/bin/gh" "$BIN/gh"; GH="$BIN/gh"; fi
fi
echo "STATUS: GitHub tool OK ($("$GH" --version | head -1))"

# 3. GitHub sign-in through the browser. The one-time code goes to the clipboard and GitHub opens by itself.
if ! "$GH" auth status --hostname github.com >/dev/null 2>&1; then
  LOG="$(mktemp)"
  "$GH" auth login --hostname github.com --git-protocol https --web --skip-ssh-key --clipboard </dev/null >"$LOG" 2>&1 &
  PID=$!
  for _ in $(seq 1 20); do grep -q -E '[A-Z0-9]{4}-[A-Z0-9]{4}' "$LOG" && break; sleep 1; done
  CODE="$(grep -o -E '[A-Z0-9]{4}-[A-Z0-9]{4}' "$LOG" | head -1)"
  [ -n "$CODE" ] || { cat "$LOG"; kill "$PID" 2>/dev/null; fail "GitHub did not give a sign-in code"; }
  if copy_text "$CODE" && open_url "https://github.com/login/device"; then
    echo "SAY: A GitHub page just opened in your browser. Sign in to GitHub if it asks, press $PASTE_KEY to paste the code (it is already copied: $CODE), click Continue, then click Authorize. Tell me when the page says you are all set."
  else
    echo "SAY: Open github.com/login/device in your browser, sign in if it asks, type this code: $CODE, click Continue, then click Authorize. Tell me when the page says you are all set."
  fi
  echo "STATUS: WAITING_GITHUB_SIGNIN (this script keeps waiting up to 15 minutes)"
  wait "$PID" || { cat "$LOG"; fail "GitHub sign-in did not finish. Run this script again for a new code."; }
  rm -f "$LOG"
fi
"$GH" auth setup-git --hostname github.com >/dev/null 2>&1 || fail "could not connect git to GitHub"
LOGIN="$("$GH" api user --jq .login 2>/dev/null)"
echo "STATUS: signed in to GitHub as $LOGIN"

# 4. Access to the Tier3 repos. A pending Tier3-Media invite is accepted here, so nobody clicks Join.
if ! "$GH" api "repos/$ORG/$KIT" --jq .name >/dev/null 2>&1; then
  if "$GH" api user/memberships/orgs --jq '.[] | select(.state=="pending") | .organization.login' 2>/dev/null | grep -qx "$ORG"; then
    "$GH" api -X PATCH "user/memberships/orgs/$ORG" -f state=active >/dev/null 2>&1 && echo "STATUS: accepted the $ORG invite"
    sleep 2
  fi
fi
if ! "$GH" api "repos/$ORG/$KIT" --jq .name >/dev/null 2>&1; then
  if "$GH" api user/memberships/orgs --jq '.[] | select(.state=="pending") | .organization.login' 2>/dev/null | grep -qx "$ORG"; then
    open_url "https://github.com/orgs/$ORG/invitation"
    echo "SAY: One more click: open your Tier3 Media invite at github.com/orgs/$ORG/invitation (it may already be open), click Join, then tell me."
  else
    echo "SAY: You're signed in to GitHub as $LOGIN, but Tier3 Media hasn't added you yet. I've drafted a message to Gustavo Ganem for you to send. I'll finish the moment they add you."
  fi
  echo "STATUS: NO_ACCESS login=$LOGIN"
  exit 20
fi
echo "STATUS: Tier3 GitHub access OK"

# 5. The Tier3 kit (Claude plugins). Uses the Claude app's own command line tool.
CLAUDE_BIN="${CLAUDE_CODE_EXECPATH:-}"
[ -x "$CLAUDE_BIN" ] || CLAUDE_BIN="$(command -v claude 2>/dev/null)"
for c in "$HOME/.local/bin/claude" "$HOME/.local/bin/claude.exe" "$HOME/.claude/local/claude"; do
  [ -x "$CLAUDE_BIN" ] && break; [ -x "$c" ] && CLAUDE_BIN="$c"
done
[ -x "$CLAUDE_BIN" ] || fail "could not find Claude's command line tool; run this from a Claude Code session"
if ! "$CLAUDE_BIN" plugin marketplace list 2>/dev/null | grep -q "tier3"; then
  "$CLAUDE_BIN" plugin marketplace add "$ORG/$KIT" >/dev/null 2>&1 || fail "could not add the Tier3 kit"
else
  "$CLAUDE_BIN" plugin marketplace update tier3 >/dev/null 2>&1
fi
"$CLAUDE_BIN" plugin install tier3-core@tier3 >/dev/null 2>&1 || fail "could not install tier3-core"
echo "STATUS: Tier3 kit installed (tier3-core)"

# 6. The client brains.
GIT="$(command -v git)"; [ "$OS" = mac ] && GIT=/usr/bin/git
g() { "$GIT" -C "$BRAINS_DIR" "$@"; }
if [ -d "$BRAINS_DIR/.git" ]; then
  g fetch --quiet origin >/dev/null 2>&1
  REMOTE_VER="$(g show origin/main:.history-version 2>/dev/null | tr -d '[:space:]')"
  LOCAL_VER="$(g config --get tier3.historyVersion 2>/dev/null)"
  if [ -n "$REMOTE_VER" ] && [ "$REMOTE_VER" != "$LOCAL_VER" ]; then
    # The brains history was cleaned for privacy: drop the old copy completely, keep nothing of it.
    g checkout --quiet -B main origin/main >/dev/null 2>&1
    g reset --quiet --hard origin/main >/dev/null 2>&1
    g stash clear >/dev/null 2>&1
    for b in $(g for-each-ref --format='%(refname:short)' refs/heads); do [ "$b" = main ] || g branch -D "$b" >/dev/null 2>&1; done
    g reflog expire --expire=now --all >/dev/null 2>&1
    g gc --quiet --prune=now >/dev/null 2>&1
    g config tier3.historyVersion "$REMOTE_VER"
  else
    g pull --ff-only --quiet >/dev/null 2>&1
  fi
else
  "$GH" repo clone "$ORG/$BRAINS" "$BRAINS_DIR" -- --quiet >/dev/null 2>&1 || fail "could not download the client brains"
  V="$(g show HEAD:.history-version 2>/dev/null | tr -d '[:space:]')"; [ -n "$V" ] && g config tier3.historyVersion "$V"
fi
g config core.hooksPath tools/githooks >/dev/null 2>&1
echo "STATUS: client brains at $BRAINS_DIR"

GUIDE="$(ls -d "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"/plugins/marketplaces/tier3/plugins/tier3-core/skills/tier3-setup/SKILL.md 2>/dev/null | head -1)"
echo "STATUS: READY gh=$GH guide=${GUIDE:-use the tier3-setup skill}"
exit 0
