<img src="examples/icon.png" width="96" alt="">

# OCR Tibetan

[![License: MIT](https://img.shields.io/badge/License-MIT-2C8049)](LICENSE)
![Platform: macOS](https://img.shields.io/badge/Platform-macOS-2460A8)
![Script: Tibetan Uchen](https://img.shields.io/badge/Script-Tibetan%20Uchen-BF2F2B)

Copy Tibetan text off your Mac's screen. Drag a box around the text, and it is on your clipboard, ready to paste.

macOS can already copy text out of pictures, but not Tibetan. This fills that gap. It is free and works offline; your screenshots never leave your Mac.

It works on plain text, and on white text over a busy background, like this:

![White Tibetan caption over prayer flags and mountains](examples/flags.png)

What it reads from the caption:

```
ང་ཚོས་བོད་ཡིག་སློབ་སྦྱོང་བྱེད།
```

It also reads flat photos of printed pages, like this one from a prayer book:

![Six lines of black Tibetan print on a page](examples/page.jpg)

What it reads:

```
རང་གཞན་དོན་གཉིས་ལྷུན་གྱིས་གྲུབ་པར་ཤོག །གང་དུ་སྐྱེས་པའི་སྐྱེ་
བ་ཐམས་ཅད་དུ། །མཐོ་རིས་ཡོན་ཏན་བདུན་ལྡན་ཐོབ་པར་ཤོག །སྐྱེས་
མ་ཐག་ཏུ་ཆོས་དང་འཕྲད་གྱུར་ཅིག །ཚུལ་བཞིན་སྒྲུབ་པའི་རང་དབང་
ཡོད་པར་ཤོག །དེར་ཡང་བླ་མ་དམ་པ་མཉེས་བྱེད་ཅིང་། །ཉིན་དང་
མཚན་དུ་ཆོས་ལ་སྤྱོད་པར་ཤོག །ཆོས་རྟོགས་ནས་ནི་སྙིང་པོའི་དོན་
གྲུབ་སྟེ། །ཚེ་དེར་སྲིད་པའི་རྒྱ་མཚོ་བརྒལ་བར་ཤོག །སྲིད་པར་དམ་
```

## Install

1. Download **OCR-Tibetan.dmg** from the [latest release](https://github.com/Kris102/OCR-Tibetan/releases/latest).
2. Open it and drag **OCR Tibetan** onto **Applications**.
3. Open it from Applications. The first time, your Mac says it can't check the app, because it is free and not registered with Apple. Click Done, then go to System Settings → Privacy & Security, scroll down and click **Open Anyway**. You only do this once.

Nothing else to install. It needs macOS 13 or later, on Apple silicon or Intel.

## Use

1. Press Cmd+Space, type **OCR Tibetan** and press Return.
2. Drag a box around the text. Leave a little space around it.
3. Wait a few seconds for "Tibetan text copied", then paste.

You can also drop a picture onto the app.

The first time, macOS asks to let the app see your screen. Allow it in System Settings → Privacy & Security → Screen & System Audio Recording, then open the app again. You may need to allow it again after an update.

## What to expect

On clear computer text it gets about 99 letters in 100 right, so give the result a quick check.

- Best on clear, printed-style (Uchen, དབུ་ཅན་) text in straight lines.
- Over a busy background, the text must be white or close to it.
- Similar letters can be mixed up, small marks such as the one under གྲྭ can be missed, and very small text is harder.
- Photos of a page need straight, level lines. Drag over one page or a few lines, not a whole open book.
- Neat handwritten Uchen sometimes works. Umê (དབུ་མེད་) is not supported.

Tested on macOS 26 with Apple silicon only. Older versions and Intel Macs are untested; reports are welcome.

## How it works

1. `src/prep.swift` cleans the picture: it finds the lines, evens out shading or picks white letters out of a busy background, and makes thin letters thicker.
2. `src/read.js` reads each line eleven times, with two different Tibetan models at several sizes. The readings then vote on every syllable, helped by the rules of Tibetan spelling.
3. `src/main.swift` is the app: it takes the picture, runs the two steps above and copies the text.

You can also use it from Terminal, which prints the text instead of copying it:

```bash
"/Applications/OCR Tibetan.app/Contents/MacOS/OCR Tibetan" picture.png
```

## Build it yourself

You need [Node](https://nodejs.org) and Apple's Command Line Tools (`xcode-select --install`).

```bash
./build.sh
./test.sh
```

The app and the DMG end up in `dist`. `test.sh` checks the app against the example pictures.

## Remove

Drag OCR Tibetan from Applications to the Bin.

## Thanks

- The two Tibetan models are [Bod_uchen_tesseract](https://huggingface.co/BDRC/Bod_uchen_tesseract) by the Buddhist Digital Resource Center (CC0) and the standard Tibetan model from [Tesseract](https://github.com/tesseract-ocr/tessdata_best) (Apache 2.0).
- The reading engine is [Tesseract](https://github.com/tesseract-ocr/tesseract), through [tesseract.js](https://github.com/naptha/tesseract.js) (both Apache 2.0).

All of these come inside the app. See [THIRD-PARTY.md](THIRD-PARTY.md) for the details. This project is not affiliated with any of them.

## License

[MIT](LICENSE)
