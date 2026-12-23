---
id: pixi-at-2x-means-half-size
title: Put @2x in a file name only for a double-size picture
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 1
enforceability: judge
tags: [pixi]
applies_to:
  - "@2x"
  - "resolution"
  - "Assets.load"
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Name a picture `name@2x.png` only when it really has twice the pixels of the size you want; otherwise leave the suffix out.

## Why
PixiJS reads `@2x` in the file name as resolution 2 and shows the picture at half its pixel size. The picture looks too small, and nothing in the code explains why.

## Do
```ts
import { Assets, Sprite, type Texture } from "pixi.js";

export async function loadIcon(): Promise<Sprite> {
  const texture = await Assets.load<Texture>("icons/star-64.png");
  return new Sprite(texture);
}
```

## Don't
```ts
import { Assets, Sprite, type Texture } from "pixi.js";

export async function loadIcon(): Promise<Sprite> {
  const texture = await Assets.load<Texture>("icons/star-64@2x.png");
  const icon = new Sprite(texture);
  icon.scale.set(2);
  return icon;
}
```
