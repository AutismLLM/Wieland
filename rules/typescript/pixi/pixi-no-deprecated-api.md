---
id: pixi-no-deprecated-api
title: Use the current name instead of a deprecated one
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 2
enforceability: check
tags: [pixi]
applies_to:
  - "app.view"
  - "container.name"
  - "cacheAsBitmap"
  - "new Text(string, style)"
detect:
  oxlint: [typescript/no-deprecated]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Replace deprecated calls with the name the declaration points to: `app.canvas` for `app.view`, `label` for `name`, `cacheAsTexture()` for `cacheAsBitmap`, `new Text({ text, style })` for positional arguments.

## Why
PixiJS 8 keeps many v7 names as aliases that warn on every use and disappear in a later version. Code written from memory of v7 often lands on them.

## Do
```ts
import { type Application, Text } from "pixi.js";

export function mount(app: Application): void {
  document.body.appendChild(app.canvas);
  app.stage.addChild(new Text({ text: "Ready", style: { fill: 0xffffff } }));
}
```

## Don't
```ts
import { type Application, Text } from "pixi.js";

export function mount(app: Application): void {
  document.body.appendChild(app.view);
  app.stage.addChild(new Text("Ready", { fill: 0xffffff }));
}
```

## Notes
The detector works on types, so in a PixiJS project it also reports deprecated browser and library calls.
