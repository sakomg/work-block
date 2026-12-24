# Install Work Block with a coding agent

Step-by-step instructions for any coding agent that can run shell commands on the Mac, such as Codex, Claude Code, Cursor or Gemini CLI. The person at the keyboard is called "the user" below. A person can follow the same steps in Terminal without an agent.

Work Block blocks work services on a Mac during a holiday and keeps the user signed in. Read `README.md`, `install.sh` and `work` in the repository before you run them.

## Rules

- Run the steps in order. After each step compare the result with "Expect". If it differs, stop, show the output and explain it.
- Never ask for the Mac password in the chat, never store it and never pipe it to `sudo`. Commands that need it run in a Terminal window that you open, where the user types it.
- You must run on the user's Mac, not in a cloud environment. `uname` must print `Darwin`. If it does not, or if you cannot run commands, stop and give the user the steps to run in Terminal.
- Your sandbox or permission settings may block the network, `sudo` and files outside the workspace. Ask the user to approve those commands one by one. Do not turn the protection off for the whole session.
- If your tool limits how long a command may run, split the waiting loops into shorter ones.
- The hosts list reveals the employer, clients and internal systems. Do not print it, paste it in the chat, commit it or upload it. Show counts only.
- Do not edit `/etc/hosts` yourself. Do not delete cookies, sign out of anything or quit the user's apps.
- Do not run `work off` or press "Turn work off" until the user has saved their work and says yes.

## If Work Block is already installed

`test -x /usr/local/bin/work && echo INSTALLED` tells you. Then this is an update: run steps 1, 2, 3 and 5, keep the user's list, and ask the user to click the reload icon on the Work Block card at `chrome://extensions` in each work profile. Skip step 7 if `/usr/local/bin/work status` says `Block is ON.`, because the test would lift the block.

## 1. Check the Mac

```bash
uname
sw_vers -productVersion
id -Gn | tr ' ' '\n' | grep -x admin || echo "NOT ADMIN"
profiles status -type enrollment
df -h / | tail -1
```

Expect: `Darwin`, version 13 or later, `admin`, and at least 5 GB free.

- Version below 13 or `NOT ADMIN`: stop. Work Block cannot be installed.
- `MDM enrollment: Yes`: the company manages this Mac. Ask the user whether IT allows changes to `/etc/hosts` and unpacked browser extensions. Continue only after a clear yes.

## 2. Install Apple's command line tools if they are missing

They provide `git` and the Swift compiler. Nothing else is needed: no Homebrew, Node or Python.

```bash
if xcode-select -p >/dev/null 2>&1 && xcrun --find swiftc >/dev/null 2>&1 && xcrun --find git >/dev/null 2>&1; then
  echo "TOOLS OK"
else
  cat > /tmp/work-block-tools.command <<'EOF'
#!/bin/bash
flag=/tmp/.com.apple.dt.CommandLineTools.installondemand.in-progress
touch "$flag"
echo "Looking for Apple's command line tools..."
label=$(softwareupdate --list 2>/dev/null | sed -n 's/^.*Label: \(Command Line Tools.*\)$/\1/p' | sort -V | tail -1)
if [ -n "$label" ]; then
  echo "Installing $label. Enter your Mac password. Nothing shows while you type."
  sudo softwareupdate --install "$label" --verbose
else
  echo "Not offered by Software Update. Use the Apple window that opens now."
  xcode-select --install
fi
rm -f "$flag"
echo "Done. You can close this window."
EOF
  chmod +x /tmp/work-block-tools.command
  open -a Terminal /tmp/work-block-tools.command
  echo "TOOLS INSTALLING"
fi
```

If it printed `TOOLS INSTALLING`, tell the user to type the password in the Terminal window. The download is large. Repeat this check once a minute until it passes:

```bash
xcode-select -p && xcrun swiftc --version && xcrun git --version && rm -f /tmp/work-block-tools.command
```

Expect: a path and two versions. If `swiftc` asks for a license, open Terminal and have the user run `sudo xcodebuild -license accept`.

## 3. Download Work Block

```bash
mkdir -p ~/dev && cd ~/dev
if [ -d work-block/.git ]; then git -C work-block pull --ff-only; else git clone https://github.com/sakomg/work-block.git; fi
cd ~/dev/work-block && git status -sb && ls install.sh work app extension
```

Expect: `## main...origin/main` and the listed files. If `git clone` fails, check the network with `curl -I https://github.com`.

## 4. Prepare the hosts list

`hosts.example.txt` covers common hosts of Microsoft 365, Slack, Box, Salesforce and Atlassian. It has no company or client sites, so those stay open until the user adds them. Ask the user which case applies.

**A. A colleague gave them a `hosts.txt`.** Ask for its path. Do not open it. Replace the path below:

```bash
mkdir -p ~/.config/work-block
[ -e ~/.config/work-block/hosts.txt ] && cp -p ~/.config/work-block/hosts.txt ~/.config/work-block/hosts.previous.txt
install -m 600 "$HOME/Downloads/hosts.txt" ~/.config/work-block/hosts.txt
```

**B. They have no list.** Collect candidates from the history of the work browser profile, without printing them. First show the profiles and ask which one is for work:

```bash
cd ~/Library/Application\ Support
for f in "Google/Chrome" "Microsoft Edge" "BraveSoftware/Brave-Browser" "Vivaldi" "Arc/User Data" "Dia/User Data"; do
  for d in "$f"/Default "$f"/Profile\ *; do
    [ -f "$d/History" ] && echo "$d = $(plutil -extract "profile.info_cache.$(basename "$d").name" raw -o - "$f/Local State" 2>/dev/null)"
  done
done
```

Then put the chosen folder in `PROFILE`:

```bash
PROFILE="$HOME/Library/Application Support/Google/Chrome/Profile 1"
mkdir -p ~/.config/work-block && T=$(mktemp -d) && cp "$PROFILE/History" "$T/h"
sqlite3 "$T/h" "select distinct lower(substr(u, 1, instr(u || '/', '/') - 1)) from (select substr(url, instr(url, '://') + 3) u from urls where url like 'http%' and last_visit_time / 1000000 - 11644473600 > cast(strftime('%s', 'now', '-90 days') as integer))" |
  grep -E '^([a-z0-9_-]+\.)+[a-z][a-z0-9-]+$' | sort -u > ~/.config/work-block/candidates.txt
rm -r "$T"; chmod 600 ~/.config/work-block/candidates.txt
wc -l < ~/.config/work-block/candidates.txt
open -e ~/.config/work-block/candidates.txt
```

The user deletes every personal line in TextEdit, keeps the work hosts and saves. The next command adds them to the common list. When they say it is ready:

```bash
[ -e ~/.config/work-block/hosts.txt ] && cp -p ~/.config/work-block/hosts.txt ~/.config/work-block/hosts.previous.txt
{ grep -vE 'your-company|example\.com' ~/dev/work-block/hosts.example.txt; echo; echo "# My work hosts"; cat ~/.config/work-block/candidates.txt; } > ~/.config/work-block/hosts.new.txt
install -m 600 ~/.config/work-block/hosts.new.txt ~/.config/work-block/hosts.txt && rm ~/.config/work-block/hosts.new.txt ~/.config/work-block/candidates.txt
open -e ~/.config/work-block/hosts.txt
```

Ask the user to delete common services that they need during the holiday.

```bash
grep -cE '^[a-z0-9]' ~/.config/work-block/hosts.txt
```

`Operation not permitted` means that macOS hides the browser data. Do not work around it. Ask the user to write the list by hand: `open -e ~/.config/work-block/hosts.txt` after step 5.

Tell the user that hosts shared with personal accounts or other clients, such as `slack.com` or `login.salesforce.com`, stop working for those too.

## 5. Install

The installer asks for the Mac password, so run it in Terminal:

```bash
open -a Terminal ~/dev/work-block/install.sh
```

Tell the user to type the password there. Then wait and check:

```bash
for i in $(seq 1 60); do cmp -s ~/dev/work-block/work /usr/local/bin/work && break; sleep 2; done
cmp ~/dev/work-block/work /usr/local/bin/work && echo "COMMAND OK"
codesign --verify ~/Applications/"Work Block.app" && echo "APP OK"
ls ~/.config/work-block/extension/manifest.json
/usr/local/bin/work list | wc -l
/usr/local/bin/work status
```

Expect: `COMMAND OK`, `APP OK`, the manifest path, the number of hosts in the list and `Block is OFF.` If `work list` reports a host that is not valid, have the user correct that line: names only, no `https://`, paths or `*`.

## 6. Load the browser extension

The installer already copied the extension to `~/.config/work-block/extension`. While work is off it blocks every page in the work profile, also sites missing from the list. It works in Chrome, Edge, Brave, Vivaldi, Opera, Arc and Dia.

Browsers do not allow loading it from the command line, so the user does it. Skip it for Safari and Firefox, and if work has no separate browser profile. **Never load it in a personal profile: it blocks every page there.**

```bash
printf %s "$HOME/.config/work-block/extension" | pbcopy
```

Tell the user, for each work profile:

1. Open a window of the work profile and go to `chrome://extensions`.
2. Turn on Developer mode.
3. Click Load unpacked, press Cmd+Shift+G, paste the path with Cmd+V, press Enter and click Select.
4. Check that the Work Block card appears and is turned on.

When they are done, wait 30 seconds and run `/usr/local/bin/work check`. Expect the work profile under `Open work profiles` while its window is open.

## 7. Test

Ask the user to save their work. Listed apps will quit and work tabs will reload. After a clear yes:

```bash
open ~/Applications/"Work Block.app"
```

The user presses **Turn work off** and types the password. Wait 30 seconds, then run:

```bash
/usr/local/bin/work status
/usr/local/bin/work check
```

Expect: `Block is ON.` and `not blocked: 0`. An open work profile must be marked `(pages blocked)`. Ask the user to confirm that a work site does not open and a personal site does.

Then the user presses **Turn work on**. Expect `Block is OFF.` from `work status`, and work sites that open without a new sign-in after up to 30 seconds.

## 8. Report

Tell the user:

- which steps passed, which did not, and the number of hosts;
- before the trip: follow "Before the trip" in `README.md`. Mention work sign-ins in the personal browser profile and work projects in the code editor;
- during the trip: do not press Turn work on, and do not open work links in a personal profile;
- after the trip: press Turn work on;
- the phone is not covered: check work mail, chat and sign-in apps there;
- only the listed hosts are blocked, so this is not a guarantee. They should agree the trip with their security team first.

To remove everything: `open -a Terminal ~/dev/work-block/uninstall.sh`.
