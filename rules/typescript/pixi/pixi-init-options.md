---
id: pixi-init-options
title: Pass application options to app.init(), not to the constructor
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: deny
tier: 3
enforceability: gate
tags: [pixi]
applies_to:
  - "new Application({ ... })"
  - "app.init"
detect:
  oxlint: [wieland-pixi/init-options]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Create the application with `new Application()` and pass every option to `await app.init({ ... })`.

## Why
In PixiJS 8 the constructor ignores its options: size, background and resolution silently stay at their defaults. The renderer only exists once `init` has resolved.

## Do
```ts
import { Application } from "pixi.js";

export async function start(): Promise<Application> {
  const app = new Application();
  await app.init({ resizeTo: window, background: 0x101418 });
  document.body.appendChild(app.canvas);
  return app;
}
```

## Don't
```ts
import { Application } from "pixi.js";

export async function start(): Promise<Application> {
  const app = new Application({ resizeTo: window, background: 0x101418 });
  await app.init();
  document.body.appendChild(app.canvas);
  return app;
}
```
