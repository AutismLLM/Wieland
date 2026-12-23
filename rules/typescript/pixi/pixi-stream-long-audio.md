---
id: pixi-stream-long-audio
title: Stream long music and start it inside a tap
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 1
enforceability: judge
tags: [pixi]
applies_to:
  - "streaming: true"
  - "sound.play"
  - "autoplay"
  - "music"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Load music with `streaming: true` so it stays compressed, decode only short effects, and start the first sound inside a tap or click.

## Why
Decoded audio takes about 10 MB per minute in stereo, so a few songs fill the memory a phone gives a page. Browsers also keep audio silent until the person touches the page, and sounds played before that all start together at the first tap.

## Do
```ts
import "@pixi/sound";
import { sound } from "@pixi/sound";
import { Assets } from "pixi.js";

export async function prepareMusic(button: HTMLButtonElement): Promise<void> {
  Assets.add({ alias: "theme", src: "audio/theme.mp3", data: { loop: true, streaming: true } });
  await Assets.load("theme");
  button.addEventListener("click", () => {
    void sound.play("theme");
  }, { once: true });
}
```

## Don't
```ts
import { sound } from "@pixi/sound";

export function prepareMusic(): void {
  sound.add("theme", { url: "audio/theme.mp3", loop: true, preload: true, autoPlay: true });
}
```

## Notes
Streaming needs `@pixi/sound` 6.1 or later. iPhones ignore `volume` on a plain `<audio>` element; use the volume of the sound or its channel.
