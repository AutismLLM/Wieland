---
id: pixi-shape-then-style
title: Draw the shape first, then fill or stroke it
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: deny
tier: 3
enforceability: gate
tags: [pixi]
applies_to:
  - "beginFill"
  - "drawRect"
  - "lineStyle"
  - "endFill"
detect:
  oxlint: [wieland-pixi/no-v7-graphics]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Write `graphics.rect(...).fill(...)` and `.stroke({ width, color })`; never `beginFill`, `lineStyle`, `drawRect` or `endFill`.

## Why
The v7 calls survive only as deprecated aliases that warn at run time and will be removed. In v8 the order is reversed: a style applies to the shape before it, so mixing both styles paints the wrong shape.

## Do
```ts
import { Graphics } from "pixi.js";

export function createPanel(width: number, height: number): Graphics {
  return new Graphics()
    .roundRect(0, 0, width, height, 8)
    .fill(0x22303c)
    .stroke({ width: 2, color: 0xffffff });
}
```

## Don't
```ts
import { Graphics } from "pixi.js";

export function createPanel(width: number, height: number): Graphics {
  const panel = new Graphics();
  panel.lineStyle(2, 0xffffff);
  panel.beginFill(0x22303c);
  panel.drawRoundedRect(0, 0, width, height, 8);
  panel.endFill();
  return panel;
}
```

## Notes
The detector follows a `Graphics` through constants, class fields and typed parameters. A class of your own with a method called `drawRect` is not touched.
