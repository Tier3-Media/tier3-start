# Tier3 Media: Windows starter for Claude.
# Claude runs this only on a Windows PC where bash is not available yet (Claude then uses PowerShell).
# It gets Git for Windows installed, which gives Claude bash and git, then hands over to start.sh.
# Every line that starts with "SAY:" is what Claude tells the person, word for word.
# Lines that start with "STATUS:" are for Claude. Safe to run again.
#
# Exit codes: 0 Git is ready (quit and reopen Claude, then run start.sh), 12 waiting for the Git install.

$ErrorActionPreference = 'SilentlyContinue'

$bashPaths = @(
  "$env:ProgramFiles\Git\bin\bash.exe",
  "${env:ProgramFiles(x86)}\Git\bin\bash.exe",
  "$env:LOCALAPPDATA\Programs\Git\bin\bash.exe"
)
$bash = $bashPaths | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1

if (-not $bash) {
  Start-Process "https://git-scm.com/downloads/win"
  Write-Output "SAY: A Git download page just opened in your browser. Click the first download link (Git for Windows, 64-bit), open the file when it finishes, then click Next on every screen and Install at the end (the default choices are right). Tell me when it says Completing the Git Setup."
  Write-Output "STATUS: WAITING_GIT (run this script again after they say done)"
  exit 12
}

Write-Output "STATUS: Git for Windows found at $bash"
Write-Output "SAY: Git is installed. Now quit Claude completely (right-click the Claude icon next to the clock at the bottom right, then Quit), open it again, start a new session and paste the same Tier3 setup line again."
Write-Output "STATUS: READY_FOR_START_SH (after the restart, run start.sh with bash)"
exit 0
