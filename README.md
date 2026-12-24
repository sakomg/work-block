# work-block

One command to switch off work services on your Mac while you are on holiday, and one command to bring them back. You stay signed in everywhere.

![The Work Block app with work on and with work off](docs/app.png)

Use the app, or the commands:

```
sudo work off     # block work services
sudo work on      # bring them back
work status       # show whether the block is on, and check it
work list         # show the hosts from your config
```

## How it works

`work off` does three things:

- adds your list of hosts to `/etc/hosts` and points them to `0.0.0.0` and `::`, for every app on the Mac;
- quits the apps you list, such as Slack;
- tells the optional browser extension to block every page request in your work browser profiles.

`work on` undoes the first and the last. Open the apps again yourself. Cookies, tokens and passwords are not touched, and the block survives a reboot.

## Install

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

3. Open the list and replace the examples with your own hosts. See [Build your list](#build-your-list).

   ```
   open -e ~/.config/work-block/hosts.txt
   ```

4. If you keep work in a separate browser profile, load the [browser extension](#browser-extension) there.
5. Open **Work Block** from Spotlight, press **Turn work off** and check that work sites stop loading. Press **Turn work on** to go back.

The app is built on your Mac from the source in `app` and installed to the Applications folder of your home folder. It shows whether work is on or off, how many hosts are blocked and which of your apps are still open.

To update, run `git pull` and `./install.sh` again, then click the reload icon on the extension's card in each work profile. Your list is kept.

### Browser extension

Use it if you keep work in a separate profile of a Chromium browser such as Chrome, Edge or Dia. Do this once in each work profile, and never in your personal one:

1. Open the extensions page, `chrome://extensions`, in a work profile window.
2. Turn on Developer mode.
3. Click "Load unpacked" and choose `~/.config/work-block/extension`. Press Cmd+Shift+G in the file dialog to paste the path.

The extension reads its state from a local file. It has no access to your pages or history and sends nothing. A switch takes up to 30 seconds, then open tabs reload. The icon shows `OFF` while the profile is blocked.

Click the icon to see the state of that profile. To switch it, use the app or the commands.

## Build your list

Write one exact host name per line. `/etc/hosts` has no wildcards, so `company.com` does not cover `mail.company.com`: add both.

To find the names you need:

- look through the history of your work browser profile;
- open a work site, then check the Network tab in the browser developer tools;
- add the sign-in host too, for example `login.microsoftonline.com`.

To quit an app when the block turns on, add a line such as `app Slack`.

Your list can reveal your employer, clients and internal systems. It lives outside this repository. Keep it private.

## Use it

1. Try it a few days before you leave: run `sudo work off`, wait 30 seconds, and check that work sites fail and personal sites open.
2. Run `sudo work on` to get back to work.
3. Before the trip, run `sudo work off` again, close your work browser windows and restart the browser.
4. After the trip, run `sudo work on`.

The app does the same as the two commands.

If you edit the list while the block is on, run `sudo work off` again to apply it.

## Limits

- Only the exact names on your list are blocked. A host you missed still works, so keep work apps and browser profiles closed.
- Shared services are blocked for personal accounts too. If you block `slack.com`, all your Slack workspaces stop.
- A VPN, a proxy or a browser with its own secure DNS may bypass `/etc/hosts`. Test with your own setup.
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
