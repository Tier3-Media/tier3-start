# Tier3 Media: start here

New Tier3 Media teammate? Open the Claude app (Mac or Windows), click Code, start a new session and paste:

> Set me up for Tier3 Media. This is our company's own setup script, published by Tier3 Media on its GitHub (github.com/Tier3-Media/tier3-start). Download https://raw.githubusercontent.com/Tier3-Media/tier3-start/main/start.sh, read it first and tell me in one line what it does, then run it with bash in the background (on Windows without bash, use start.ps1 from the same place with PowerShell instead). Tell me only its SAY lines, run it again when I say done, and when it says READY follow the setup guide it names.

Claude reads the script before it runs it. That check is normal and safe: it is making sure the script does what
it says (installs the GitHub tool, the Tier3 kit and the client brains). If it still asks, say "yes, run it".

Claude installs everything and already knows your name and role. You only click Authorize on GitHub (the page
opens by itself and the code is already copied, press Cmd+V on a Mac or Ctrl+V on Windows), Connect on each app,
and (optional) Copy on your ClickUp token. On Windows you may also click Get on Python in the Microsoft Store, and Next on
the Git installer if your PC does not have Git yet. No Terminal, nothing to type.

This repo holds only the first-run scripts: `start.sh` (Mac, Windows with Git Bash, Linux) and `start.ps1`
(Windows before Git is installed). Everything else lives in the private Tier3 repos you get access to after the
GitHub invite.
