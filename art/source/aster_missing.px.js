// Aster missing animations: jump (4f), fire (4f), hurt (3f), dodge (4f)
// Matches art/source/palette.json and 48x56 frame size (foot_pivot: [24, 51]).

pal({
  k: "#111b2a", // ink
  d: "#243447", // dark
  c: "#3c5865", // cloth
  b: "#638291", // blue
  s: "#a6b8ad", // silver
  l: "#e2dcc2", // light
  n: "#c58d65", // skin
  f: "#e5b58b", // face
  h: "#342e35", // hair
  H: "#665047", // hairlight
  z: "#91704f", // bronze
  g: "#c5a572", // gold
  a: "#56cdc4", // cyan
  w: "#aff5dc", // glow
});

function poly(c, pts, k) { c.poly(pts.flat(), k); }

// Shared helper to draw Aster's base silhouette at an offset and pose
function drawAster(c, opt = {}) {
  const ox = opt.ox || 0;
  const oy = opt.oy || 0;
  const lean = opt.lean || 0; // head/torso horizontal shift
  const legFar = opt.legFar || [0, 0]; // [dx_foot, dy_foot]
  const legNear = opt.legNear || [0, 0];
  const armDx = opt.armDx || 0;
  const armDy = opt.armDy || 0;
  const rifleDx = opt.rifleDx || 0;
  const rifleDy = opt.rifleDy || 0;
  const hitFlash = !!opt.hitFlash;

  // 1. Backpack (behind torso)
  c.rect(9 + ox + lean, 20 + oy, 9, 17, "k");
  c.rect(10 + ox + lean, 21 + oy, 7, 14, "z");
  c.rect(11 + ox + lean, 23 + oy, 4, 8, "g");
  c.rect(10 + ox + lean, 32 + oy, 7, 2, "d");

  // 2. Far leg
  const ffx = legFar[0], ffy = legFar[1];
  poly(c, [
    [18 + ox + lean, 35 + oy],
    [24 + ox + lean, 35 + oy],
    [24 + ox + ffx, 47 + oy + ffy],
    [26 + ox + ffx, 50 + oy + ffy],
    [16 + ox + ffx, 50 + oy + ffy],
    [16 + ox + ffx, 46 + oy + ffy],
  ], "k");
  poly(c, [
    [19 + ox + lean, 36 + oy],
    [23 + ox + lean, 36 + oy],
    [22 + ox + ffx, 45 + oy + ffy],
    [17 + ox + ffx, 46 + oy + ffy],
  ], "d");
  c.rect(18 + ox + ffx, 46 + oy + ffy, 8, 3, "d");
  c.rect(18 + ox + ffx, 49 + oy + ffy, 9, 2, "s");

  // 3. Near leg
  const nfx = legNear[0], nfy = legNear[1];
  poly(c, [
    [18 + ox + lean, 35 + oy],
    [24 + ox + lean, 35 + oy],
    [24 + ox + nfx, 47 + oy + nfy],
    [26 + ox + nfx, 50 + oy + nfy],
    [16 + ox + nfx, 50 + oy + nfy],
    [16 + ox + nfx, 46 + oy + nfy],
  ], "k");
  poly(c, [
    [19 + ox + lean, 36 + oy],
    [23 + ox + lean, 36 + oy],
    [22 + ox + nfx, 45 + oy + nfy],
    [17 + ox + nfx, 46 + oy + nfy],
  ], "c");
  c.rect(18 + ox + nfx, 46 + oy + nfy, 8, 3, "d");
  c.rect(18 + ox + nfx, 49 + oy + nfy, 9, 2, "s");

  // 4. Far arm
  poly(c, [
    [23 + ox + lean, 23 + oy],
    [28 + ox + lean, 24 + oy],
    [30 + ox + armDx, 35 + oy + armDy],
    [26 + ox + armDx, 36 + oy + armDy],
    [23 + ox + lean, 29 + oy],
  ], "d");

  // 5. Torso
  poly(c, [
    [16 + ox + lean, 20 + oy],
    [25 + ox + lean, 20 + oy],
    [28 + ox + lean, 27 + oy],
    [26 + ox + lean, 37 + oy],
    [16 + ox + lean, 37 + oy],
    [14 + ox + lean, 26 + oy],
  ], "k");
  poly(c, [
    [17 + ox + lean, 21 + oy],
    [24 + ox + lean, 21 + oy],
    [26 + ox + lean, 27 + oy],
    [24 + ox + lean, 35 + oy],
    [17 + ox + lean, 35 + oy],
    [16 + ox + lean, 26 + oy],
  ], "c");
  c.rect(17 + ox + lean, 22 + oy, 3, 13, "b");
  c.rect(19 + ox + lean, 22 + oy, 4, 3, "g");
  c.rect(17 + ox + lean, 35 + oy, 9, 3, "z");
  c.rect(20 + ox + lean, 35 + oy, 3, 2, "g");
  // Aether core on chest
  c.rect(22 + ox + lean, 26 + oy, 4, 5, "k");
  c.rect(23 + ox + lean, 27 + oy, 2, 3, hitFlash ? "w" : "a");

  // 6. Head & hair
  poly(c, [
    [17 + ox + lean, 9 + oy],
    [24 + ox + lean, 8 + oy],
    [28 + ox + lean, 13 + oy],
    [27 + ox + lean, 20 + oy],
    [22 + ox + lean, 22 + oy],
    [17 + ox + lean, 19 + oy],
  ], "k");
  poly(c, [
    [19 + ox + lean, 11 + oy],
    [25 + ox + lean, 11 + oy],
    [27 + ox + lean, 15 + oy],
    [26 + ox + lean, 19 + oy],
    [22 + ox + lean, 20 + oy],
    [19 + ox + lean, 18 + oy],
  ], "n");
  c.rect(23 + ox + lean, 13 + oy, 4, 5, "f");
  c.px(25 + ox + lean, 14 + oy, "k");
  c.px(26 + ox + lean, 14 + oy, "k");
  poly(c, [
    [16 + ox + lean, 13 + oy],
    [15 + ox + lean, 10 + oy],
    [18 + ox + lean, 9 + oy],
    [18 + ox + lean, 7 + oy],
    [21 + ox + lean, 8 + oy],
    [24 + ox + lean, 6 + oy],
    [26 + ox + lean, 9 + oy],
    [28 + ox + lean, 10 + oy],
    [27 + ox + lean, 13 + oy],
    [22 + ox + lean, 11 + oy],
    [20 + ox + lean, 15 + oy],
    [18 + ox + lean, 15 + oy],
  ], "h");
  c.rect(19 + ox + lean, 9 + oy, 5, 2, "H");

  // 7. Near arm & rifle
  poly(c, [
    [16 + ox + lean, 23 + oy],
    [20 + ox + lean, 22 + oy],
    [23 + ox + armDx, 29 + oy + armDy],
    [30 + ox + armDx, 30 + oy + armDy],
    [30 + ox + armDx, 33 + oy + armDy],
    [20 + ox + armDx, 33 + oy + armDy],
    [16 + ox + lean, 28 + oy],
  ], "k");
  poly(c, [
    [17 + ox + lean, 24 + oy],
    [20 + ox + lean, 24 + oy],
    [22 + ox + armDx, 30 + oy + armDy],
    [28 + ox + armDx, 31 + oy + armDy],
    [28 + ox + armDx, 32 + oy + armDy],
    [20 + ox + armDx, 31 + oy + armDy],
  ], "b");

  if (!opt.hideRifle) {
    c.rect(27 + ox + rifleDx, 27 + oy + rifleDy, 14, 5, "k");
    c.rect(29 + ox + rifleDx, 28 + oy + rifleDy, 12, 2, "s");
    c.rect(30 + ox + rifleDx, 30 + oy + rifleDy, 5, 2, "z");
    c.rect(35 + ox + rifleDx, 29 + oy + rifleDy, 4, 1, opt.charge ? "w" : "a");
  }

  if (hitFlash) {
    // Small impact spark at front shoulder
    c.px(27 + ox + lean, 22 + oy, "w");
    c.px(28 + ox + lean, 21 + oy, "a");
  }
}

// 1. JUMP (4 frames: crouch takeoff -> rising -> apex -> landing prep)
anim("aster_jump", { w: 48, h: 56, fps: 10 },
  frame((c) => drawAster(c, { oy: 3, lean: 1, legFar: [3, -3], legNear: [-2, -3], armDx: -1, armDy: 1, rifleDx: -1, rifleDy: 1 })),
  frame((c) => drawAster(c, { oy: -4, lean: 1, legFar: [4, -5], legNear: [-3, -2], armDx: 1, armDy: -2, rifleDx: 1, rifleDy: -2, charge: true })),
  frame((c) => drawAster(c, { oy: -5, lean: 0, legFar: [3, -3], legNear: [-3, -3], armDx: 0, armDy: -1, rifleDx: 0, rifleDy: -1 })),
  frame((c) => drawAster(c, { oy: -1, lean: 1, legFar: [2, 0], legNear: [-1, 0], armDx: 1, armDy: 1, rifleDx: 1, rifleDy: 1 }))
);

// 2. FIRE (4 frames: aim charge -> muzzle blast + recoil -> follow-through -> recover)
anim("aster_fire", { w: 48, h: 56, fps: 14 },
  frame((c) => {
    drawAster(c, { oy: 0, legFar: [3, 0], legNear: [-2, 0], armDy: -1, rifleDy: -1, charge: true });
    c.px(41, 27, "a");
  }),
  frame((c) => {
    drawAster(c, { ox: -1, oy: 0, lean: -1, legFar: [4, 0], legNear: [-2, 0], armDx: -1, armDy: -1, rifleDx: -1, rifleDy: -1, charge: true });
    // Muzzle flash
    poly(c, [[40, 26], [46, 24], [47, 27], [46, 30], [40, 29]], "a");
    poly(c, [[40, 27], [44, 26], [45, 27], [44, 28], [40, 28]], "w");
    c.px(47, 25, "w");
    c.px(47, 29, "w");
  }),
  frame((c) => {
    drawAster(c, { ox: -1, oy: 0, legFar: [3, 0], legNear: [-2, 0], armDx: -1, armDy: -2, rifleDx: -1, rifleDy: -2 });
    c.px(42, 26, "a");
    c.px(44, 25, "w");
  }),
  frame((c) => {
    drawAster(c, { oy: 0, legFar: [3, 0], legNear: [-2, 0] });
  })
);

// 3. HURT (3 frames: hit flash knockback -> stagger -> recover)
anim("aster_hurt", { w: 48, h: 56, fps: 12 },
  frame((c) => drawAster(c, { ox: -2, oy: -1, lean: -1, legFar: [4, 0], legNear: [0, 0], armDx: -2, armDy: 2, rifleDx: -2, rifleDy: 2, hitFlash: true })),
  frame((c) => drawAster(c, { ox: -2, oy: 1, lean: -2, legFar: [4, -1], legNear: [-1, -1], armDx: -2, armDy: 3, rifleDx: -2, rifleDy: 3 })),
  frame((c) => drawAster(c, { ox: -1, oy: 0, lean: 0, legFar: [3, 0], legNear: [-2, 0], armDx: -1, armDy: 1, rifleDx: -1, rifleDy: 1 }))
);

// 4. DODGE (4 frames: dash crouch -> full dash + aether trail -> glide -> brake)
anim("aster_dodge", { w: 48, h: 56, fps: 16 },
  frame((c) => {
    drawAster(c, { ox: -1, oy: 3, lean: 2, legFar: [-3, -3], legNear: [3, -3], armDx: -1, armDy: 1, rifleDx: -1, rifleDy: 1, charge: true });
    c.rect(5, 28, 4, 2, "a");
    c.px(4, 28, "w");
  }),
  frame((c) => {
    drawAster(c, { ox: 3, oy: 4, lean: 3, legFar: [-6, -4], legNear: [4, -4], armDx: 2, armDy: 1, rifleDx: 2, rifleDy: 1, charge: true });
    // Aether dash trail behind backpack
    c.hline(1, 27, 9, "a");
    c.hline(3, 28, 7, "w");
    c.hline(2, 31, 8, "a");
    c.hline(4, 34, 6, "a");
  }),
  frame((c) => {
    drawAster(c, { ox: 2, oy: 3, lean: 2, legFar: [-4, -3], legNear: [4, -3], armDx: 1, armDy: 1, rifleDx: 1, rifleDy: 1, charge: true });
    c.hline(3, 27, 6, "a");
    c.hline(5, 31, 5, "w");
  }),
  frame((c) => {
    drawAster(c, { ox: 0, oy: 1, lean: 1, legFar: [-1, -1], legNear: [4, -1], armDx: 0, armDy: 0, rifleDx: 0, rifleDy: 0 });
  })
);
