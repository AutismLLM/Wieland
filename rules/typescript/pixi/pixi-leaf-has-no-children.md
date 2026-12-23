---
id: pixi-leaf-has-no-children
title: Add children to a Container, never to a Sprite, Graphics or Text
category: pixi
language: typescript
module: pixi
ts_version: "7.0"
severity: deny
tier: 3
enforceability: gate
tags: [pixi]
applies_to:
  - "sprite.addChild"
  - "graphics.addChild"
  - "particleContainer.addChild"
detect:
  oxlint: [wieland-pixi/leaf-children]
autofix: false
sources: [wieland]
status: stable
reviewed: "2026-12-23"
---

## Rule
Group objects in a `Container`; `Sprite`, `Graphics`, `Text`, `Mesh` and their variants are leaves, and a `ParticleContainer` takes particles through `addParticle`.

## Why
PixiJS 8 renders leaves without looking for children. `addChild` on a leaf logs a deprecation today and stops working later; on a `ParticleContainer` it throws.

## Do
```ts
import { Container, Sprite, Text, type Texture } from "pixi.js";

export function createCard(texture: Texture, title: string): Container {
  const card = new Container();
  card.addChild(new Sprite(texture), new Text({ text: title }));
  return card;
}
```

## Don't
```ts
import { Sprite, Text, type Texture } from "pixi.js";

export function createCard(texture: Texture, title: string): Sprite {
  const card = new Sprite(texture);
  card.addChild(new Text({ text: title }));
  return card;
}
```
