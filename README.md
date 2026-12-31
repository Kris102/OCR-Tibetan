<img src="examples/icon.png" width="96" alt="">

# OCR Tibetan

[![License: MIT](https://img.shields.io/badge/License-MIT-2C8049)](LICENSE)
![Platform: macOS](https://img.shields.io/badge/Platform-macOS-2460A8)
![Script: Tibetan Uchen](https://img.shields.io/badge/Script-Tibetan%20Uchen-BF2F2B)

Copy Tibetan text off your Mac's screen. Drag a box around the text, and it is on your clipboard, ready to paste.

macOS can already copy text out of pictures, but not Tibetan. This fills that gap. It is free and works offline once installed; your screenshots never leave your Mac.

It works on plain text, and on white text over a busy background, like this:

![White Tibetan caption over prayer flags and mountains](examples/flags.png)

What it reads from the caption:

```
ང་ཆོས་བོད་ཡིག་སློབ་སྦྱོང་བྱེད།
```

One letter is wrong here: ཚོས came out as ཆོས. That is a typical slip, so give the result a quick check.

## Install

You need a Mac with [Node](https://nodejs.org) and Apple's Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/Kris102/OCR-Tibetan.git
cd OCR-Tibetan
./install.sh
```

The installer downloads about 60 MB in total, builds the app on your Mac, and puts it in the Applications folder inside your home folder. It does not need your password.

## Use

1. Press Cmd+Space, type **OCR Tibetan** and press Return.
2. Drag a box around the text. Leave a little space around it.
3. Wait a few seconds for "Tibetan text copied", then paste.

You can also drop a picture onto the app.

The first time, macOS asks to let the app see your screen. Allow it in System Settings → Privacy & Security → Screen & System Audio Recording, then open the app again. You may need to allow it again after an update.

## What to expect

It makes mistakes, so check the result against the picture.

- Best on clear, printed-style (Uchen, དབུ་ཅན་) text in straight lines.
- Over a busy background, the text must be white or close to it.
- Similar letters can be mixed up, small marks such as the one under གྲྭ can be missed, and very small text is harder.
- Handwriting and Umê (དབུ་མེད་) are not supported.

Developed on macOS 26 with Apple silicon and Node 26. Other versions are untested; reports are welcome.

## How it works

1. `src/prep.swift` cleans the picture: it finds the lines, evens out shading or picks white letters out of a busy background, and makes thin letters thicker.
2. `src/read.js` reads each line at several sizes and margins, then takes a vote on every syllable.
3. `src/ocr.sh` ties these together and copies the result.

To use it from a script:

```bash
"$HOME/Library/Application Support/OCR Tibetan/ocr.sh" picture.png
```

`./test.sh` checks the installed copy against the example pictures.

## Remove

```bash
./uninstall.sh
```

## Thanks

- The Tibetan model is [Bod_uchen_tesseract](https://huggingface.co/BDRC/Bod_uchen_tesseract) by the Buddhist Digital Resource Center (CC0).
- The reading engine is [Tesseract](https://github.com/tesseract-ocr/tesseract), through [tesseract.js](https://github.com/naptha/tesseract.js) (both Apache 2.0).

Both are downloaded during installation and are not included here. This project is not affiliated with either.

## License

[MIT](LICENSE)
