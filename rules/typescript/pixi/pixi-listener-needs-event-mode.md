---
id: pixi-listener-needs-event-mode
title: Give every object that listens for pointers an eventMode
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: deny
tier: 3
enforceability: gate
tags: [pixi]
applies_to:
  - "on('pointertap')"
  - "onpointerdown"
  - "eventMode"
detect:
  oxlint: [wieland-pixi/event-mode]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
An object with a pointer listener sets `eventMode` to `"static"`, or `"dynamic"` when it moves under a resting pointer; this includes `app.stage` and 3D nodes.

## Why
The default `eventMode` is `"passive"`, which never fires the object's own listeners. Nothing warns: the button is drawn and does nothing.

## Do
```ts
import { Sprite, type Texture } from "pixi.js";

export function createButton(texture: Texture, press: () => void): Sprite {
  const button = new Sprite(texture);
  button.eventMode = "static";
  button.cursor = "pointer";
  button.on("pointertap", press);
  return button;
}
```

## Don't
```ts
import { type Container, Sprite, Texture } from "pixi.js";

export function addButton(parent: Container, press: () => void): void {
  const button = new Sprite(Texture.WHITE);
  button.on("pointertap", press);
  parent.addChild(button);
}
```

## Notes
The detector reports only an object created in the same file that never leaves it except into a parent: not returned, exported, stored or passed on, and with no `eventMode` of its own. It stays silent in a file that sets `eventMode` on objects of unknown origin, such as parameters or the children of a container. When a project changes the default for all objects (`app.init({ eventMode: "static" })` in another file), it still asks for the explicit line, which does no harm.
