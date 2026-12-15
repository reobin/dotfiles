# `reobin/dotfiles` (macOS)

Ever evolving dotfiles for macOS. Personal setup, take what you like.

## Get started

```sh
git clone git@github.com:reobin/dotfiles.git $HOME/dotfiles
cd $HOME/dotfiles
./macos/init
```

## Manual steps

Everything is handled by `./macos/init` except the Helium extensions, which
Chromium only wires up through the browser UI.

### Tab keys

To enable option+i for Inbox, option+c for Chats, and option+j/k for the next
and previous chat in the Hermes app window, put your Hermes hostname
(without `https://` or a path) in `helium/hermes-host`. Run `bash helium/setup`
after adding, changing, or removing it, then reload the extension and Hermes.
`./macos/init` also generates the manifest. Both local files are ignored by git.

1. Open `chrome://extensions` in Helium and enable developer mode.
2. Load unpacked, then select `helium/extensions/tab-keys`.
3. Open `chrome://extensions/shortcuts` and bind the group commands to
   `option+l` and `option+h`, and the close-others command to `option+o`.
   Chromium suggests at most four shortcuts, and the `j`/`k` pairs already take
   them.

### Surfingkeys

1. Install Surfingkeys, then enable "Allow access to file URLs" for it in
   `chrome://extensions`.
2. Open its options page and set "Load settings from" to
   `file:///Users/<you>/.config/surfingkeys/config.js`. The path has to be
   absolute, `~` and `$HOME` are not expanded.

Surfingkeys reads that file on browser start. After editing it, press "Load
settings from" on the options page to pick the change up.
