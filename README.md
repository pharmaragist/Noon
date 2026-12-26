<p align="center">
  <img src="logo.svg" width="320" alt="Noon Logo" />
</p>

<h1 align="center" style="font-family: 'Climate Crisis', sans-serif;">Noon</h1>

<p align="center">
  <img src="https://img.shields.io/badge/Arch_Linux-1793D1?style=for-the-badge&logo=arch-linux&logoColor=white" alt="Arch Linux" />
  <img src="https://img.shields.io/badge/Fedora-51A2DA?style=for-the-badge&logo=fedora&logoColor=white" alt="Fedora" />
  <img src="https://img.shields.io/badge/libqt-41CD52?style=for-the-badge&logo=qt&logoColor=white" alt="libqt" />
</p>

<p align="center">
  My daily driver dotfiles for the past 1.5 years.<br />
  Built with <strong>libqt</strong>. Uses <strong>Climate Crisis</strong> for the Noon title where custom fonts are supported.
</p>

---

## Install

```sh
git clone https://github.com/pharmaracist/Noon.git
cd Noon
./install.sh
```

## Screenshots

<table>
  <tr>
    <td><img src="https://hyprnoon.github.io/Noon-Docs/assets/images/1.png" alt="Screenshot 1" /></td>
    <td><img src="https://hyprnoon.github.io/Noon-Docs/assets/images/2.png" alt="Screenshot 2" /></td>
  </tr>
  <tr>
    <td><img src="https://hyprnoon.github.io/Noon-Docs/assets/images/3.png" alt="Screenshot 3" /></td>
    <td><img src="https://hyprnoon.github.io/Noon-Docs/assets/images/4.png" alt="Screenshot 4" /></td>
  </tr>
  <tr>
    <td><img src="https://hyprnoon.github.io/Noon-Docs/assets/images/5.png" alt="Screenshot 5" /></td>
    <td><img src="https://hyprnoon.github.io/Noon-Docs/assets/images/6.png" alt="Screenshot 6" /></td>
  </tr>
  <tr>
    <td colspan="2"><img src="https://hyprnoon.github.io/Noon-Docs/assets/images/7.png" alt="Screenshot 7" /></td>
  </tr>
</table>

## Structure

- `dots/shared/` — shared configs (including Noon Quickshell shell under `.config/noon`)
- `dots/arch/` — Arch-specific configs
- `dots/fedora/` — Fedora-specific configs
- `install.sh` — installer script
