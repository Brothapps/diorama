<p align="center"><img src="assets/icon.png" width="160" alt="Diorama"></p>
<h1 align="center">Diorama</h1>
<p align="center">A tidy Desktop in one click.</p>
<p align="center"><a href="README.ca.md">Català</a></p>

<p align="center"><a href="https://buy.stripe.com/eVq28qdPi7Mh9o56DX24000"><img src="assets/coffee.svg" width="236" alt="Buy us a coffee"></a></p>

<p align="center"><img src="assets/before-after.png" width="760" alt="Before and after tidying the Desktop"></p>

A native Mac app. In Catalan, Spanish, English, French, German and Japanese: it follows the language of your Mac. You can pick another one in the app's Language menu.

## What it does

- **Tidy** moves the loose files on your Desktop to `Desktop/Diorama`, into folders by type: captures, images, videos, audio, documents, code, archives and others.
- **Undo** puts everything back where it was.
- **Click a coloured box** to leave that type of file on the Desktop.
- **Keep it tidy** puts away on its own whatever has been there for more than a day, while Diorama is open.

## How it stays safe

- It never deletes or overwrites a file. If two have the same name, both are kept.
- It leaves folders, aliases, hidden files and unfinished downloads alone.
- Its only connection: when you open it or come back to it, and every hour while it is open, it asks GitHub whether there is a new version, without sending anything about you, and you can turn that off in its menu.

## Install

**[Download Diorama](https://github.com/Brothapps/diorama/releases/latest/download/Diorama.dmg)**, open the file and drag Diorama to Applications. It needs macOS 14 or later and works on Apple Silicon and Intel Macs. It is signed and checked by Apple.

### Build it yourself

It takes one command. It needs macOS 14 or later and the Swift tools (`xcode-select --install`).

```bash
git clone https://github.com/Brothapps/diorama.git
cd diorama
./build.sh          # creates dist/Diorama.app
```

Then drag `dist/Diorama.app` to Applications.

## Development

The test uses a pretend Desktop inside the folder you give it, never yours.

```bash
mkdir -p /tmp/test/Escriptori
dist/Diorama.app/Contents/MacOS/Diorama --selftest /tmp/test
```

The texts live in `Sources/*/Resources/<language>.lproj`. `python3 tools/strings.py` checks that no translation is missing.

## Related apps

- [Panorama](https://github.com/Brothapps/panorama): your disk as a world you can fly over
- [Cosmorama](https://github.com/Brothapps/cosmorama): frees what development tools leave behind
- [Sonorama](https://github.com/Brothapps/sonorama): volume for each app
- [Botview](https://github.com/Brothapps/botview): what your coding agents are doing

## Contributing

Issues and pull requests are welcome.

## License

[MIT](LICENSE)
