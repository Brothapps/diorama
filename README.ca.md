<p align="center"><img src="assets/icon.png" width="160" alt="Diorama"></p>
<h1 align="center">Diorama</h1>
<p align="center">L'Escriptori net amb un clic.</p>
<p align="center"><a href="README.md">English</a></p>

<p align="center"><a href="https://buy.stripe.com/eVq28qdPi7Mh9o56DX24000"><img src="assets/coffee.ca.svg" width="278" alt="Convida'ns a un cafè"></a></p>

<p align="center"><img src="assets/ca/before-after.png" width="760" alt="L'Escriptori abans i després d'endreçar-lo"></p>

App nativa per a Mac. En català, castellà, anglès, francès, alemany i japonès: segueix l'idioma del Mac. Al menú Idioma de l'app en pots triar un altre.

## Què fa

- **Endreça** desa els fitxers solts de l'Escriptori a `Escriptori/Diorama`, en carpetes per tipus: captures, imatges, vídeos, àudio, documents, codi, arxius i altres.
- **Desfés** ho torna tot on era.
- **Clica una caixa de color** per deixar aquell tipus de fitxer a l'Escriptori.
- **Mantén-lo net** endreça sol el que faci més d'un dia que hi és, mentre Diorama és obert.

## Per què és segura

- No esborra ni sobreescriu mai cap fitxer. Si n'hi ha dos amb el mateix nom, es queden tots dos.
- No toca les carpetes, els àlies, els fitxers ocults ni les baixades a mitges.
- L'única connexió que fa: quan l'obres o hi tornes, i cada hora mentre és oberta, pregunta a GitHub si hi ha una versió nova, sense enviar res sobre tu, i ho pots desactivar al menú de l'app.

## Instal·lar

**[Descarrega Diorama](https://github.com/Brothapps/diorama/releases/latest/download/Diorama.dmg)**, obre el fitxer i arrossega Diorama a Aplicacions. Cal macOS 14 o posterior, i va tant amb Apple Silicon com amb Intel. Està signada i revisada per Apple.

### Compila-la tu

Es fa amb una sola ordre. Cal macOS 14 o posterior i les eines de Swift (`xcode-select --install`).

```bash
git clone https://github.com/Brothapps/diorama.git
cd diorama
./build.sh          # crea dist/Diorama.app
```

Després, arrossega `dist/Diorama.app` a Aplicacions.

## Desenvolupament

La prova fa servir un escriptori fals dins de la carpeta que li dius, mai el teu.

```bash
mkdir -p /tmp/prova/Escriptori
dist/Diorama.app/Contents/MacOS/Diorama --selftest /tmp/prova
```

## Altres apps de la família

- [Panorama](https://github.com/Brothapps/panorama): el teu disc com un món que pots sobrevolar
- [Cosmorama](https://github.com/Brothapps/cosmorama): allibera el que deixen les eines de desenvolupament
- [Sonorama](https://github.com/Brothapps/sonorama): el volum de cada app per separat
- [Botview](https://github.com/Brothapps/botview): què fan els teus agents de programació

## Col·laborar

S'accepten incidències i pull requests.

## Llicència

[MIT](LICENSE)
