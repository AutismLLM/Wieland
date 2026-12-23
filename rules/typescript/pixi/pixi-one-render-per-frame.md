---
id: pixi-one-render-per-frame
title: Let either the application or your code draw the frame, not both
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: warn
tier: 2
enforceability: check
tags: [pixi]
applies_to:
  - "app.render()"
  - "app.ticker.add"
  - "autoStart: false"
detect:
  oxlint: [wieland-pixi/one-render]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
The application renders by itself on its ticker. Code that calls `app.render()` in the loop first runs `app.ticker.remove(app.render, app)`; code that calls `app.ticker.update()` does not call `app.render()` as well.

## Why
Two renders per frame cost twice the time and look the same, so nobody notices until a phone gets hot. `autoStart: false` only stops the clock; the render call stays registered.

## Do
```ts
import type { Application } from "pixi.js";

export function runLoop(app: Application, step: (seconds: number) => void): void {
  app.ticker.remove(app.render, app);
  app.ticker.add((ticker) => {
    step(ticker.deltaMS / 1000);
    app.render();
  });
  app.ticker.start();
}
```

## Don't
```ts
import type { Application } from "pixi.js";

export function runLoop(app: Application, step: (seconds: number) => void): void {
  app.ticker.add((ticker) => {
    step(ticker.deltaMS / 1000);
    app.render();
  });
}
```

## Notes
Advice only: the file that removes the built-in render may be another one.
