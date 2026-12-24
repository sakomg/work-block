# work-block

One command to switch off work services on your Mac while you are on holiday, and one command to bring them back. You stay signed in everywhere.

```
sudo work off     # block work services
sudo work on      # bring them back
work status       # show whether the block is on, and check it
work list         # show the hosts from your config
```

## How it works

`work off` adds your list of hosts to `/etc/hosts` and points them to `0.0.0.0` and `::`, so requests to those names never leave your Mac. It also quits the apps you list, such as Slack. `work on` removes exactly that section.

Nothing runs in the background, and the block survives a reboot. Cookies, tokens and passwords are not touched.

## Install

You need macOS and an administrator account. The script runs with `sudo`, so read it first: it is one short file.

```
git clone https://github.com/sakomg/work-block.git
cd work-block
sudo install -d /usr/local/bin
sudo install -o root -g wheel -m 755 work /usr/local/bin/work
```

Create your list:

```
mkdir -p ~/.config/work-block
cp -n hosts.example.txt ~/.config/work-block/hosts.txt
open -e ~/.config/work-block/hosts.txt
```

## Build your list

Write one exact host name per line. `/etc/hosts` has no wildcards, so `company.com` does not cover `mail.company.com`: add both.

To find the names you need:

- look through the history of your work browser profile;
- open a work site, then check the Network tab in the browser developer tools;
- add the sign-in host too, for example `login.microsoftonline.com`.

To quit an app when the block turns on, add a line such as `app Slack`.

Your list can reveal your employer, clients and internal systems. It lives outside this repository. Keep it private.

## Use it

1. Try it a few days before you leave: run `sudo work off`, restart your browser, and check that work sites fail and personal sites open.
2. Run `sudo work on` to get back to work.
3. Before the trip, run `sudo work off` again, close your work browser windows and restart the browser.
4. After the trip, run `sudo work on`.

If you edit the list while the block is on, run `sudo work off` again to apply it.

## Limits

- Only the exact names on your list are blocked. A host you missed still works, so keep work apps and browser profiles closed.
- Shared services are blocked for personal accounts too. If you block `slack.com`, all your Slack workspaces stop.
- A VPN, a proxy or a browser with its own secure DNS may bypass `/etc/hosts`. Test with your own setup.
- Sessions can still expire on their own while you are away.
- This prevents accidental connections. It is not a security boundary, and it does not replace your employer's rules on travel and work data.

## Uninstall

```
sudo work on
sudo rm /usr/local/bin/work
rm -r ~/.config/work-block
```

Each time the block turns on, your previous file is copied to `/etc/hosts.before-work-block`. Delete it when you no longer need it.

## License

MIT
