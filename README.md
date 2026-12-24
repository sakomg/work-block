# work-block

One command to switch off work services on your Mac while you are on holiday, and one command to bring them back. You stay signed in everywhere.

![The Work Block app with work on and with work off](docs/app.png)

It has three parts:

| Part | What it does | Where it works |
| --- | --- | --- |
| Mac app | The switch, and a view of what is still active | macOS 13 or later |
| `work` command | Blocks the hosts on your list for every app on the Mac. The app uses it too | macOS 13 or later |
| [Browser extension](#browser-extension) | Blocks every page in your work browser profile, also sites missing from your list | Chrome, Edge, Brave, Vivaldi, Opera, Arc, Dia |

Use the app, or the commands:

```
sudo work off     # block work services
sudo work on      # bring them back
work status       # show whether the block is on, and check it
work check        # show work activity that is still left on this Mac
work addresses    # look up the addresses of your hosts, for the connections check
work list         # show the hosts from your config
```

## How it works

`work off` does three things:

- adds your list of hosts to `/etc/hosts` and points them to `0.0.0.0` and `::`, for every app on the Mac;
- quits the apps you list, such as Slack;
- tells the optional browser extension to block every page request in your work browser profiles.

`work on` undoes the first and the last. Open the apps again yourself. Cookies, tokens and passwords are not touched, and the block survives a reboot.

## Install

### With a coding agent

Paste this into any agent that can run commands on your Mac, such as Codex, Claude Code, Cursor or Gemini CLI. It installs what is missing and checks each step. You type your Mac password, review the hosts list and load the browser extension.

```
Install Work Block on this Mac. Fetch these instructions with curl and follow them step by step:
https://raw.githubusercontent.com/sakomg/work-block/main/docs/install-with-agent.md
Read them fully first. Stop and ask me whenever a step needs me or the result differs from what is expected.
```

### Without an agent

You need macOS 13 or later and an administrator account. If your Mac is managed by your company, check with IT first: it may restrict changes to `/etc/hosts` or browser extensions.

1. Install Apple's command line tools, if you do not have them:

   ```
   xcode-select --install
   ```

2. Download and install Work Block. The installer asks for your Mac password. The files are short, so read them first.

   ```
   git clone https://github.com/sakomg/work-block.git
   cd work-block
   ./install.sh
   ```

3. Open the list. It starts with common hosts of Microsoft 365, Slack, Box, Salesforce and Atlassian. Delete what you do not use for work and add your own company hosts. See [Build your list](#build-your-list).

   ```
   open -e ~/.config/work-block/hosts.txt
   ```

4. If you keep work in a separate browser profile, load the [browser extension](#browser-extension) there. The installer copies its files to your Mac, but only you can add it to the browser.
5. Open **Work Block** from Spotlight, press **Turn work off** and check that work sites stop loading. Press **Turn work on** to go back.

The app is built on your Mac from the source in `app` and installed to the Applications folder of your home folder. It shows your current IP address and country, whether work is on or off, how many hosts are blocked, which of your apps are still open and [what is still active](#what-is-still-active).

### Update

Run `git pull` and `./install.sh` in the `work-block` folder, then click the reload icon on the extension's card in each work profile. Your list is kept, so new hosts in `hosts.example.txt` are not added to it. Compare the two if you want them.

### Browser extension

Use it if you keep work in a separate profile of a Chromium browser such as Chrome, Edge, Brave, Vivaldi, Opera, Arc or Dia. Safari and Firefox cannot load it, see [Browsers](#browsers). Without a separate work profile you do not need it.

**Never load it in your personal profile: it blocks every page there.** Do this once in each work profile:

1. Open the extensions page, `chrome://extensions`, in a work profile window.
2. Turn on Developer mode.
3. Click "Load unpacked" and choose `~/.config/work-block/extension`. Press Cmd+Shift+G in the file dialog to paste the path.
4. Turn work off in the app, wait 30 seconds and check that no page opens in this profile.

The extension reads its state from a local file. It has no access to your pages or history and sends nothing. A switch takes up to 30 seconds, then open tabs reload. The icon shows `OFF` while the profile is blocked. If you do not see it, open the extensions menu in the toolbar and pin Work Block.

Click the icon to see the state of that profile. The extension has no switch of its own: use the app or the commands.

### Browsers

`/etc/hosts` applies to every browser. The rest depends on the browser:

| Browser | Extension | Open work profiles | Work connections |
| --- | --- | --- | --- |
| Chrome, Edge, Brave, Vivaldi, Opera, Arc, Dia and other Chromium browsers | Yes | Yes | Yes |
| Firefox, Zen and other Firefox browsers | No | Yes, if named in your list | Yes |
| Safari | No | No, macOS protects its profiles | Yes, as "Safari (WebKit)" |

Name a work profile in your list to watch it without the extension: `profile Work`. The name matches in every browser.

If you use a whole browser only for work, add it as an app, for example `app Safari` or `app Google Chrome`. It then quits when you turn work off.

## Build your list

Write one exact host name per line. `/etc/hosts` has no wildcards, so `company.com` does not cover `mail.company.com`: add both.

To find the names you need:

- look through the history of your work browser profile;
- open a work site, then check the Network tab in the browser developer tools;
- add the sign-in host too, for example `login.microsoftonline.com`.

To quit an app when the block turns on, add a line such as `app Slack`. To watch a browser profile, add a line such as `profile Work`.

Your list can reveal your employer, clients and internal systems. It lives outside this repository. Keep it private.

## Use it

Try it a few days before you leave: press **Turn work off**, wait 30 seconds, and check that work sites fail and personal sites open. Press **Turn work on** to get back to work. `sudo work off` and `sudo work on` do the same.

If you edit the list while the block is on, run `sudo work off` again to apply it.

### Before the trip

1. Agree the trip with your security team. Your employer may not allow work devices or accounts in some countries.
2. Close the tabs in your work browser profiles. Browsers can restore them at the next start.
3. Look for work sign-ins in your personal profile. Links from mail and chat often open there, and the extension does not protect it. Delete the cookies of work sites, such as Slack or Microsoft 365. You will need to sign in to them again in that profile.
4. Close work projects in your code editor. Extensions and command line tools can sign in by themselves, often through a shared host such as `login.salesforce.com`. Add that host to your list.
5. Press **Turn work off** while you are still at home. Check that Hosts shows all blocked, and that Open work profiles and Work connections show "None" or "pages blocked".
6. Check your phone. Work Block does not cover it: look at mail, calendar, chat and sign-in apps.

### During the trip

Do not press **Turn work on**, do not open work links and do not approve sign-in requests on your phone.

### After the trip

Press **Turn work on** and open your work apps again.

## What is still active

The app repeats these checks every 5 seconds while it is open. `work check` prints the same. The checks only read local state and contact nothing.

| Indicator | What it looks for |
| --- | --- |
| Open work profiles | Browser profiles that have the Work Block extension or are named in your list, and that a browser has loaded. A profile can stay loaded after you close its windows, until you quit the browser. |
| Work connections | Programs in your account with a live connection to an address that belonged to one of your hosts when they were last looked up. |
| Background tasks | Running programs or loaded background jobs of common work software: Microsoft updater, Teams, Outlook, OneDrive, Company Portal, Slack, Zoom, Webex, Box, Cisco VPN, GlobalProtect, Zscaler and Jamf, plus the apps on your list. |
| Work syncs | OneDrive and Box folders, and Exchange accounts in macOS. |

Some browsers load all profiles at start, even if you do not open them. A profile marked "pages blocked" is loaded, but its extension is on and the browser has saved the rule that blocks every page there.

The button next to a line helps you deal with it:

- **Quit** closes the app or browser, with its personal windows too. Reopen the browser with your personal profile only.
- **Check now** looks up the addresses of your hosts and saves them in `~/.config/work-block/addresses.txt`. This asks your DNS server for the names on your list and does not connect to them. `work off` does the same just before it blocks the hosts, so you need the button only if there are no saved addresses.
- **Allow access** opens Full Disk Access in System Settings and shows the app in Finder. macOS hides the account list and the data of some browsers, such as Chrome, Edge and Firefox, from other apps. Turn Work Block on in that list, or drag it there, and reopen it. This lets the app read all your files, so it is your choice: without it these lines say "Not checked". You may need to allow it again after an update.
- **Open accounts** and **Open settings** open the place in System Settings where you can turn a sync or a background item off.

Keep in mind:

- "Safari (WebKit)" can also be another app that shows web pages through the macOS web engine, such as Mail.
- Large services share addresses, so a personal site can show up under Work connections. For example, many Salesforce customers are on the same servers. Close the tabs you suspect and see if the line clears.
- Close all tabs in your work profiles before you turn work off. Otherwise the browser may restore them at its next start, and they will try to connect.
- Work syncs shows what is set up, even if your hosts list already blocks it.
- "None" means none of these checks found anything. It does not cover software they do not know.

## Current IP

The card on the left shows the address and country that websites see, so you can tell whether your VPN is on. It also shows the provider, the owner of the address, the network type, the location and the time zone, and whether a VPN or a system proxy is on.

A Mac cannot know its public address by itself. When you open the app, switch to it or change networks, it asks `www.cloudflare.com/cdn-cgi/trace` for the address and country. It then asks `ipwho.is` about each new address. The VPN and proxy lines come from your Mac. The `work` command never does any of this.

These databases can be wrong. "Data center" usually means a VPN or a server, and websites can see that too. The card does not cover a proxy set inside a browser or another app.

## Limits

- Only the exact names on your list are blocked. A host you missed still works, so keep work apps and browser profiles closed.
- Shared services are blocked for personal accounts too. If you block `slack.com`, all your Slack workspaces stop.
- A VPN, a proxy, iCloud Private Relay or a browser with its own secure DNS may bypass `/etc/hosts`. Test with your own setup.
- The extension blocks page requests. It does not cover the browser's own traffic or other extensions, so keep work profiles closed.
- Sessions can still expire on their own while you are away.
- This prevents accidental connections. It is not a security boundary, and it does not replace your employer's rules on travel and work data.

## Uninstall

```
./uninstall.sh
```

This lifts the block and removes the command and the app. Remove the extension in each work profile yourself. Your list stays in `~/.config/work-block`, and a copy of your previous hosts file stays at `/etc/hosts.before-work-block`. Delete both when you no longer need them.

## License

MIT
