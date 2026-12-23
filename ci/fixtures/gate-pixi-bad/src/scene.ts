import { Material3D, Mesh3D, View3D } from "@pixi/3d";
import { Graphics as OldGraphics } from "@pixi/graphics";
import { Application, Graphics, Point, Shader, Sprite, Text, Texture } from "pixi.js";

export async function start(): Promise<void> {
  const app = new Application({ width: 800 });
  await app.init({ resolution: window.devicePixelRatio, preference: "webgl" });
  document.body.appendChild(app.view);

  const panel = new Graphics();
  panel.beginFill(0xff0000).drawRect(0, 0, 40, 20);

  const button = new Sprite(Texture.WHITE);
  button.addChild(new Text({ text: "Play" }));
  button.on("pointertap", () => undefined);
  app.stage.addChild(panel, button);

  const view = new View3D();
  view.root.addChild(new Mesh3D({ material: new Material3D({ alpha: 0.4 }) }));
  view.root.removeChildren();

  const label = new Text({ text: "" });
  app.ticker.add((ticker) => {
    const next = new Point(1, 2);
    panel.x += ticker.elapsedMS * next.x;
    label.text = String(ticker.deltaMS);
    app.render();
  });
}

export function legacy(): OldGraphics {
  return new OldGraphics();
}

export function createWave(vertex: string, fragment: string): Shader {
  return Shader.from({ gl: { vertex, fragment } });
}
