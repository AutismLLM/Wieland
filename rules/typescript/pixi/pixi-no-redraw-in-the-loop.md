---
id: pixi-no-redraw-in-the-loop
title: Move a drawing every frame, do not rebuild it
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 2
enforceability: check
tags: [pixi]
applies_to:
  - "graphics.clear()"
  - "text.text ="
  - "ticker.add"
detect:
  oxlint: [wieland-pixi/frame-redraw]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Animate `Graphics` through position, scale, rotation and tint; show values that change every frame in a `BitmapText`.

## Why
`clear()` and drawing again computes the whole shape anew each frame. A change to a `Text` paints it on a canvas and uploads a texture to the GPU. Both are fine once and too slow sixty times a second.

## Do
```ts
import { BitmapText, Graphics, type Container, type Ticker } from "pixi.js";

export function addTimer(parent: Container, ticker: Ticker): void {
  const bar = new Graphics().rect(0, 0, 100, 8).fill(0x66cc88);
  const label = new BitmapText({ text: "0", style: { fontFamily: "Arial", fontSize: 20 } });
  parent.addChild(bar, label);
  ticker.add(() => {
    bar.scale.x = (ticker.lastTime % 1000) / 1000;
    label.text = Math.floor(ticker.lastTime / 1000).toString();
  });
}
```

## Don't
```ts
import { Graphics, Text, type Container, type Ticker } from "pixi.js";

export function addTimer(parent: Container, ticker: Ticker): void {
  const bar = new Graphics();
  const label = new Text({ text: "0" });
  parent.addChild(bar, label);
  ticker.add(() => {
    bar.clear().rect(0, 0, (ticker.lastTime % 1000) / 10, 8).fill(0x66cc88);
    label.text = Math.floor(ticker.lastTime / 1000).toString();
  });
}
```
