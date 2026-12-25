// paperDollCompositor.ts (HTML5 Canvas / Phaser — v3 Slim Neckless + Runtime Eye Color Tinting)
export type Direction = 0 | 1 | 2 | 3; // 0: down, 1: left, 2: right, 3: up

export interface EquippedLoadout {
  body: HTMLImageElement;
  eyesBase?: HTMLImageElement;
  eyesIris?: HTMLImageElement; // White/greyscale mask
  eyeColorHex?: string;        // e.g. "#FF1E8E" or "#38F2E6"
  mouth?: HTMLImageElement;
  hairBack?: HTMLImageElement;
  tights?: HTMLImageElement;
  footwear?: HTMLImageElement;
  bottom?: HTMLImageElement;
  top?: HTMLImageElement;
  gloves?: HTMLImageElement;
  accessoryBody?: HTMLImageElement;
  hairFront?: HTMLImageElement;
  headwear?: HTMLImageElement;
}

const FRAME_W = 32;
const FRAME_H = 44;

const tintCanvas = document.createElement("canvas");
tintCanvas.width = FRAME_W;
tintCanvas.height = FRAME_H;
const tintCtx = tintCanvas.getContext("2d")!;

function drawTintedFrame(
  ctx: CanvasRenderingContext2D,
  maskImg: HTMLImageElement,
  hexColor: string,
  sx: number,
  dx: number,
  dy: number
) {
  tintCtx.clearRect(0, 0, FRAME_W, FRAME_H);
  tintCtx.imageSmoothingEnabled = false;
  tintCtx.globalCompositeOperation = "source-over";
  tintCtx.drawImage(maskImg, sx, 0, FRAME_W, FRAME_H, 0, 0, FRAME_W, FRAME_H);

  tintCtx.globalCompositeOperation = "multiply";
  tintCtx.fillStyle = hexColor;
  tintCtx.fillRect(0, 0, FRAME_W, FRAME_H);

  tintCtx.globalCompositeOperation = "destination-in";
  tintCtx.drawImage(maskImg, sx, 0, FRAME_W, FRAME_H, 0, 0, FRAME_W, FRAME_H);

  ctx.drawImage(tintCanvas, Math.round(dx), Math.round(dy));
}

export function drawPaperDollIdle(
  ctx: CanvasRenderingContext2D,
  loadout: EquippedLoadout,
  dir: Direction,
  x: number,
  y: number
) {
  ctx.imageSmoothingEnabled = false;
  const sx = dir * FRAME_W;

  const draw = (img?: HTMLImageElement) => {
    if (!img) return;
    ctx.drawImage(img, sx, 0, FRAME_W, FRAME_H, Math.round(x), Math.round(y), FRAME_W, FRAME_H);
  };

  if (dir === 3) {
    draw(loadout.body);
    draw(loadout.tights);
    draw(loadout.footwear);
    draw(loadout.bottom);
    draw(loadout.top);
    draw(loadout.gloves);
    draw(loadout.accessoryBody);
    draw(loadout.hairBack);
    draw(loadout.hairFront);
    draw(loadout.headwear);
  } else {
    draw(loadout.hairBack);
    draw(loadout.body);
    draw(loadout.eyesBase);
    if (loadout.eyesIris) {
      drawTintedFrame(ctx, loadout.eyesIris, loadout.eyeColorHex ?? "#FF1E8E", sx, x, y);
    }
    draw(loadout.mouth);
    draw(loadout.tights);
    draw(loadout.footwear);
    draw(loadout.bottom);
    draw(loadout.top);
    draw(loadout.gloves);
    draw(loadout.accessoryBody);
    draw(loadout.hairFront);
    draw(loadout.headwear);
  }
}
