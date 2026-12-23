---
id: pixi-no-legacy-packages
title: Import pixi.js, @pixi/3d and @pixi/sound, never a v7 package
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: deny
tier: 3
enforceability: gate
tags: [pixi]
applies_to:
  - "@pixi/core"
  - "@pixi/graphics"
  - "pixi3d"
  - "pixi-sound"
detect:
  oxlint: [wieland-pixi/no-legacy-packages]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Import everything 2D from `pixi.js`, 3D from `@pixi/3d` and audio from `@pixi/sound`; the split v7 packages (`@pixi/core`, `@pixi/graphics`, `@pixi/sprite`, …), `pixi3d` and `pixi-sound` do not belong next to PixiJS 8.

## Why
PixiJS 8 is one package. A v7 package brings its own copy of the engine, whose sprites, textures and tickers the v8 renderer does not know. `pixi3d` and `pixi-sound` are older, unrelated or renamed packages with a different API.

## Do
```ts
import { Container, Graphics } from "pixi.js";
import { sound } from "@pixi/sound";

export function createBadge(): Container {
  const badge = new Container();
  badge.addChild(new Graphics().circle(0, 0, 12).fill(0xffcc00));
  return badge;
}

export function chime(): void {
  void sound.play("chime");
}
```

## Don't
```ts
import { Container } from "@pixi/display";
import { Graphics } from "@pixi/graphics";

export function createBadge(): Container {
  const badge = new Container();
  badge.addChild(new Graphics().circle(0, 0, 12).fill(0xffcc00));
  return badge;
}
```

## Notes
Add-ons that support PixiJS 8 (`@pixi/react`, `@pixi/layout`, `@pixi/ui`, `@pixi/tilemap`, `pixi-filters`) are fine.
