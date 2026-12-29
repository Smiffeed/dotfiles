# My Minimal Niri Dotfiles

## 📌 About This Repository

This is a personal configuration space tailored specifically to my workflow, taste, and hardware setup. While it is built for my own daily use, I've made it public—if you are curious, you are more than welcome to look around and borrow anything you find useful!

This setup is a curated blend of various community configurations that I have combined, heavily tweaked, and customized. I have adjusted color themes, optimized application layouts, and hooked up my favorite minimalist tools to build my perfect desktop environment. 

**Note for myself and others:** This is an ongoing work in progress. These instructions serve as both an installation guideline and a personal reference for the future.

---

## 🧰 Tools & Software

### Choosing your apps

Keybinds, bars, yazi and fuzzel never name a terminal or browser. They call the role launchers in the `launch` package: `dot-term`, `dot-files` (yazi, always in foot for image previews), `dot-edit` and `dot-browse`. These read `$TERMINAL`, `$EDITOR` and `$BROWSER`; the defaults live in `launch/.config/environment.d/50-dotfiles.conf` (`dot-browse` falls back to your system default browser).

To pick different apps on one machine, create `~/.config/environment.d/90-local.conf` (not tracked), for example `TERMINAL=alacritty`, then run `systemctl --user daemon-reload` and log out and back in (the reload matters when lingering is on, because the user manager then survives logout). `./check.sh` fails if a config names an app directly instead of calling a launcher.

### 1. Core Stack
These are the foundational tools that make up this desktop environment:

| Category | Tool / Software | Notes |
| :--- | :--- | :--- |
| **Compositor** | [Niri](https://github.com/YaLTeR/niri) | Scrollable-tiling Wayland compositor |
| **Terminal** | [Foot](https://codeberg.org/dnkl/foot) | Default terminal; swap it per machine (see *Choosing your apps*) |
| **App Launcher** | [Fuzzel](https://codeberg.org/dnkl/fuzzel) | Application launcher for Wayland |
| **File Manager** | [Yazi](https://github.com/sxyazi/yazi) | Blazing fast terminal file manager |
| **Lock / Power** | [wlogout](https://github.com/ArtsyMacaw/wlogout) | Wayland logout menu |

### 2. Optional & Taste
These tools are heavily customized to my personal preferences, but are completely optional:

| Category | Tool / Software | Notes |
| :--- | :--- | :--- |
| **Emoji Picker** | [Bemoji](https://github.com/marty-oehme/bemoji) | Configured with auto-paste bypass for Wayland |
| **Keyboard Mod** | [Kanata](https://github.com/jtroo/kanata) | Advanced software keyboard remapping |

### 3. Custom Commands & Aliases
I have added a few custom quality-of-life commands to `.zshrc` to speed up common workflows:
- `ghclone <search-term>`: Instantly searches your GitHub repositories and clones the first match.
- `paste-img`: Pulls raw image data directly from your Wayland system clipboard and saves it as a `.png` file in your current directory.

### 4. Special Keybinds
- `MOD+SHIFT+V`: A universal force-paste shortcut for Wine/Proton games running under XWayland. It uses `wtype` to read your Wayland clipboard and type it out as raw keystrokes, completely bypassing the broken clipboard synchronization between Wayland and Wine!

---

## 🛠️ How it Works (GNU Stow)

This repository manages configuration files using **GNU Stow**. 

Instead of copying files directly into your system, Stow creates **symbolic links (shortcuts)** from this repository folder straight into your home (`~`) directory. Any edits you make within this repository automatically apply to your system instantly.

The folder structure is organized into modular app "packages". Notice how `.config` files and root home files (like `.zshrc`) are handled differently:

```text
~/Workspaces/dotfiles/
├── niri/              <-- Package Wrapper Name
│   └── .config/
│       └── niri/      <-- Links to ~/.config/niri/
├── waybar/
│   └── .config/
│       └── waybar/    <-- Links to ~/.config/waybar/
├── zsh/
│   └── .zshrc         <-- Links directly to ~/.zshrc
└── vim/
    └── .vimrc         <-- Links directly to ~/.vimrc
```

I prefer GNU Stow because it makes tracking and versioning configurations with Git incredibly easy.

---

## 🚀 Installation & Deployment

If you are setting this up on a fresh system or restoring a backup, follow these steps:

### 1. Install GNU Stow
Ensure Stow is installed on your Linux system:
```bash
# Fedora
sudo dnf install stow

# Arch Linux
sudo pacman -S stow

# Ubuntu/Debian
sudo apt install stow
```

### 2. Clone the Repository
Clone the dotfiles into your workspace folder:
```bash
mkdir -p ~/Workspaces
cd ~/Workspaces
git clone https://github.com/Smiffeed/dotfiles.git
cd dotfiles
```

### 3. Remove Existing Default Configurations
Stow **cannot** overwrite existing physical folders or files. You must back up or delete your current default configurations before linking:
```bash
rm -rf ~/.config/niri
rm -rf ~/.config/waybar
rm -f ~/.zshrc ~/.vimrc
```

### 4. Symlink with Stow
Run the following command from inside the `~/Workspaces/dotfiles` directory to safely generate symlinks:
```bash
stow -v -t ~ launch niri waybar noctalia zsh vim tmux mako foot fuzzel yazi pipewire nvim fcitx5
```
*   `-v` (Verbose): Prints a confirmation checklist of every link created.
*   `-t ~` (Target): Explicitly targets your User Home folder.

---

## 🔄 Managing Configurations

### Adding a New Application Package
To track a new configuration folder (e.g., `foot`), mimic the home directory layout inside the repo:
```bash
# 1. Create the mirrored directory path inside dotfiles
mkdir -p ~/Workspaces/dotfiles/foot/.config/

# 2. Move your real local configuration inside it
mv ~/.config/foot ~/Workspaces/dotfiles/foot/.config/

# 3. Use Stow to link it back to your system
cd ~/Workspaces/dotfiles
stow -v -t ~ foot
```

*Tip: If the file belongs directly in `~` (like `.bashrc`), skip the `.config` folder and put it straight in the package root (e.g. `bash/.bashrc`).*

### Restowing / Updating Links
If you add new loose script files inside an existing configuration folder, force Stow to refresh and recalculate the symlinks using **Restow (`-R`)**:
```bash
cd ~/Workspaces/dotfiles
stow -R -v -t ~ waybar
```

### Unstowing / Removing Links
To cleanly remove configurations and delete the symlinks without deleting your repository files, run **Delete (`-D`)**:
```bash
cd ~/Workspaces/dotfiles
stow -D -t ~ niri waybar
```

---

## 🔧 Troubleshooting & Hardware Fixes

### 1. NVIDIA Advanced Optimus Brightness Bug
If you have a laptop with an AMD iGPU and NVIDIA dGPU with Advanced Optimus (or a MUX switch), your brightness keys might work on battery but fail when plugged in. This happens because plugging into AC switches the display directly to the NVIDIA GPU, which hides backlight controls by default.
**Fix:** Add `nvidia.NVreg_EnableBacklightHandler=1` to your kernel parameters.
1. Edit `/etc/default/grub`
2. Add `nvidia.NVreg_EnableBacklightHandler=1` to `GRUB_CMDLINE_LINUX`
3. Run `sudo grub2-mkconfig -o /boot/grub2/grub.cfg` and reboot.

### 2. "Device busy" error with High-Res Audio (ALSA)
If you get a "device or resource busy" error when trying to use exclusive ALSA output for a high-res DAC (like a FiiO) in a music player like Strawberry, it means PipeWire is holding onto the device.
**Fix:** Instead of using ALSA bypass, just allow PipeWire to switch sample rates dynamically. 
The `pipewire` package in this repository handles this automatically (deploy via `stow pipewire`), providing seamless up-to-384kHz support without the exclusive ALSA lock errors.

---

## 🤖 AI Agent Integration & Commits

This repository includes custom AI Agent Skills (in `.agents/skills/`) designed specifically for my own AI assistant to help me manage this repository. **These are just for my personal workflow—other people do not need to use them to install or run these dotfiles.** However, you are welcome to look at them to see how I automate things!

### Syncing Changes
When pushing updates, we strictly use **Conventional Commits** (e.g., `feat(niri): update keybinds`). A script is provided to enforce this workflow:
```bash
cd ~/Workspaces/dotfiles
git add <paths>   # push.sh commits only what you staged
./push.sh "feat(scope): your commit message here"
```

---

## References
- [cachyos-niri-settings](https://github.com/CachyOS/cachyos-niri-settings/tree/master)
- [Hobbyist-dotfiles](https://github.com/BlackSparkz/hobbyist-dotfiles/tree/main)
- [New-Niri-minimal-dots](https://github.com/youngcoder45/New-Niri-minimal-dots/tree/main)
