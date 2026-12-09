// Phase VII-A Revision 3 — Aster Character Redesign Concepts & Limited Benchmarks
// Refined pixel geometry, clean obsidian ink outline, tight shared palette, 4-clip motion study.

pal({
  k: "#121520", // obsidian outline ink
  K: "#1d2333", // deep shadow ink
  s: "#d9a078", // skin base
  S: "#b47452", // skin shadow
  h: "#5d3b2b", // chestnut hair
  H: "#3c231a", // dark hair shadow
  l: "#7a523c", // hair catchlight
  r: "#c93e3a", // crimson scarf
  R: "#8c262c", // dark crimson fold
  n: "#2b4257", // slate-navy shadow
  N: "#3f5f78", // slate-navy mid
  t: "#295a63", // wanderer teal shadow
  T: "#3c7c82", // wanderer teal light
  b: "#8c5c38", // dark bronze/leather
  B: "#ba854c", // brass/leather highlight
  m: "#687c8c", // weapon/armor steel
  M: "#92a7b5", // steel highlight
  y: "#e3b34c", // amber-gold brass/visor
  c: "#45e6d8", // cyan core
  C: "#219ea6", // cyan mid
  W: "#f2fcfd", // core flare white
});
ramps("kKnNmM", "kRbB", "kHhls", "ktT", "kCcW", "kbBy");

// ============================================================================
// CONCEPT 1: EXPEDITION HUNTER (39px tall, athletic agile ranger, flowing crimson
// split-scarf, asymmetrical bronze pauldron, hip Echo Flask, Pulse Carbine)
// Drawn on 46x54 -> outline:"k" produces exact 48x56 sprite frames.
// ============================================================================
function hunterBase(c, pose) {
  const bob = pose.bob || 0;
  const stride = pose.stride || 0;
  const crouch = pose.crouch || 0;
  const air = pose.air || false;
  const lean = pose.lean || 0;
  const cx = 23 + lean;
  const y0 = 13 + bob + crouch;

  // Flowing split crimson scarf trailing behind shoulder
  const sc = pose.scarf || 0;
  c.poly([cx - 1, y0 + 9, cx - 10, y0 + 7 + sc, cx - 16, y0 + 10 + sc, cx - 12, y0 + 13 + sc, cx - 3, y0 + 12], "r");
  c.poly([cx - 2, y0 + 11, cx - 12, y0 + 13 + sc, cx - 15, y0 + 16 + sc, cx - 7, y0 + 15, cx - 2, y0 + 13], "R");
  c.line(cx - 11, y0 + 9 + sc, cx - 4, y0 + 10, "r");

  // Legs (articulated thigh + knee + cuffed boot)
  const bLegX = cx - 2 - stride * 4;
  const fLegX = cx + 1 + stride * 4;
  const legTop = y0 + 21 - crouch;
  if (air) {
    // Tucked dynamic mid-air silhouette
    c.rect(cx - 5, legTop, 4, 6, "n");
    c.rect(cx - 7, legTop + 5, 5, 4, "b");
    c.rect(cx + 1, legTop - 1, 4, 5, "N");
    c.rect(cx + 2, legTop + 3, 5, 5, "B");
  } else {
    c.rect(bLegX, legTop, 3, 7, "n");
    c.rect(bLegX - 1, legTop + 6, 4, 5, "b");
    c.rect(fLegX, legTop, 3, 7, "N");
    c.hline(fLegX, legTop + 6, 4, "B");
    c.rect(fLegX, legTop + 7, 4, 4, "b");
    c.hline(fLegX, legTop + 10, 5, "b");
  }

  // Belt-mounted glowing Cyan Echo Collector Flask (silhouetted behind hip)
  c.rect(cx - 7, y0 + 15, 4, 7, "b");
  c.hline(cx - 7, y0 + 15, 4, "B");
  c.rect(cx - 6, y0 + 16, 2, 5, "c");
  c.px(cx - 6, y0 + 17, "W");

  // Torso (fitted ranger vest + leather harness + utility belt)
  c.rect(cx - 3, y0 + 9, 8, 12, "N");
  c.rect(cx - 1, y0 + 10, 4, 9, "n");
  c.line(cx - 3, y0 + 10, cx + 3, y0 + 16, "B");
  c.hline(cx - 3, y0 + 19, 8, "b");
  c.px(cx + 1, y0 + 19, "y");

  // Asymmetrical bronze left pauldron
  c.rect(cx - 5, y0 + 8, 5, 4, "B");
  c.hline(cx - 5, y0 + 8, 4, "y");

  // Neck scarf wrap
  c.rect(cx - 3, y0 + 7, 7, 3, "r");
  c.hline(cx - 2, y0 + 9, 5, "R");

  // Head + tousled bangs & rear hair spikes (no orange fringe!)
  c.rect(cx - 2, y0 + 1, 7, 6, "s");
  c.hline(cx - 2, y0 + 6, 7, "S");
  c.poly([cx - 5, y0 + 3, cx - 4, y0 - 2, cx + 3, y0 - 3, cx + 6, y0, cx + 3, y0 + 2, cx - 2, y0 + 4], "h");
  c.hline(cx - 2, y0 - 2, 4, "l");
  c.hline(cx - 5, y0 + 4, 3, "H");
  c.px(cx + 3, y0 + 3, "k"); // alert dark eye
  c.px(cx + 2, y0 + 3, "W");

  // Two-handed compact Pulse Carbine (weapons 01 ref)
  const rec = pose.recoil || 0;
  const gx = cx + 1 - rec;
  const gy = y0 + 12;
  c.rect(gx, gy, 12, 4, "m");
  c.hline(gx + 1, gy, 10, "M");
  c.rect(gx + 4, gy + 1, 4, 2, "c");
  c.hline(gx + 11, gy + 1, 4, "K");
  c.rect(gx + 1, gy + 3, 2, 2, "b");
  c.rect(cx + 2, y0 + 12, 2, 2, "s");
  if (pose.muzzle) {
    c.poly([gx + 15, gy + 1, gx + 21, gy - 1, gx + 19, gy + 1, gx + 21, gy + 3], "c");
    c.hline(gx + 15, gy + 1, 4, "W");
  }
}

anim("hunter_bench", { w: 46, h: 54, outline: "k", fps: 10 },
  frame((c) => hunterBase(c, { bob: 0, stride: 0, scarf: 0 })),
  frame((c) => hunterBase(c, { bob: 1, stride: 0, scarf: -1 })),
  frame((c) => hunterBase(c, { bob: 0, stride: 1, lean: 1, scarf: -2 })),
  frame((c) => hunterBase(c, { bob: -1, stride: 0, lean: 1, scarf: -1 })),
  frame((c) => hunterBase(c, { bob: 0, stride: -1, lean: 1, scarf: -2 })),
  frame((c) => hunterBase(c, { bob: -1, stride: 0, lean: 1, scarf: 0 })),
  frame((c) => hunterBase(c, { bob: -4, air: true, scarf: 2 })),
  frame((c) => hunterBase(c, { bob: 2, crouch: 2, scarf: -2 })),
  frame((c) => hunterBase(c, { bob: 0, recoil: 1, muzzle: true, scarf: -1 })),
  frame((c) => hunterBase(c, { bob: 0, recoil: 0, muzzle: false, scarf: 0 }))
);

// ============================================================================
// CONCEPT 2: ECHO WANDERER (43px tall, shrouded asymmetric teal-slate poncho
// cloak with layered folds, dangling hip Echo Lantern, elongated Relic Carbine)
// ============================================================================
function wandererBase(c, pose) {
  const bob = pose.bob || 0;
  const stride = pose.stride || 0;
  const sway = pose.sway || 0;
  const air = pose.air || false;
  const cx = 23;
  const y0 = 9 + bob;

  // Slender tall boots beneath cloak hem
  const bX = cx - stride * 4;
  const fX = cx + stride * 4;
  if (air) {
    c.rect(cx - 4, y0 + 29, 3, 7, "n");
    c.rect(cx - 5, y0 + 34, 4, 4, "b");
    c.rect(cx + 2, y0 + 28, 3, 7, "N");
    c.rect(cx + 2, y0 + 33, 4, 4, "B");
  } else {
    c.rect(bX - 1, y0 + 30, 3, 7, "n");
    c.rect(bX - 2, y0 + 36, 4, 5, "b");
    c.rect(fX + 1, y0 + 30, 3, 7, "N");
    c.rect(fX + 1, y0 + 36, 4, 5, "B");
  }

  // Long Relic Marksman Rifle angled forward out of cloak
  const rec = pose.recoil || 0;
  const rx = cx + 3 - rec;
  const ry = y0 + 20;
  c.line(rx - 2, ry + 1, rx + 14, ry - 3, "m", 2);
  c.hline(rx + 2, ry - 1, 7, "y");
  c.hline(rx + 12, ry - 3, 4, "c");

  // Layered flowing poncho-cloak with clean 2-step drapery shadow & woven hem
  c.poly([cx - 5, y0 + 10, cx + 6, y0 + 10, cx + 9 + sway, y0 + 32, cx + 1, y0 + 34, cx - 7, y0 + 32, cx - 12 - sway, y0 + 28], "t");
  c.poly([cx - 5, y0 + 10, cx + 3, y0 + 10, cx + 1, y0 + 24, cx - 10 - sway, y0 + 24], "T");
  c.poly([cx + 1, y0 + 12, cx + 5 + sway, y0 + 30, cx + 2 + sway, y0 + 31, cx - 1, y0 + 15], "n");
  c.line(cx - 10 - sway, y0 + 28, cx + 8 + sway, y0 + 31, "b");
  c.hline(cx - 5, y0 + 30, 10, "C");

  // Ornate hip-suspended Echo Collector Lantern hanging outside cloak silhouette
  const lx = cx - 10 - sway;
  const ly = y0 + 25;
  c.vline(lx + 2, y0 + 21, 4, "B");
  c.rect(lx, ly, 5, 7, "y");
  c.rect(lx + 1, ly + 1, 3, 5, "c");
  c.px(lx + 2, ly + 3, "W");

  // Wrapped scarf-collar
  c.rect(cx - 4, y0 + 8, 9, 4, "N");
  c.hline(cx - 3, y0 + 9, 7, "n");

  // Draped cowl hood + clean shadowed face + bright cyan eyes (no stray chin dot)
  c.poly([cx - 8, y0 + 6, cx - 3, y0 - 1, cx + 5, y0, cx + 6, y0 + 9, cx - 4, y0 + 9], "N");
  c.hline(cx - 2, y0, 5, "M");
  c.rect(cx, y0 + 3, 5, 5, "K");
  c.rect(cx + 1, y0 + 5, 3, 2, "S");
  c.px(cx + 3, y0 + 4, "c");
  c.px(cx + 4, y0 + 4, "W");

  if (pose.muzzle) {
    c.poly([rx + 16, ry - 4, rx + 22, ry - 5, rx + 20, ry - 3, rx + 22, ry - 1], "c");
    c.hline(rx + 16, ry - 3, 4, "W");
  }
}

anim("wanderer_bench", { w: 46, h: 54, outline: "k", fps: 10 },
  frame((c) => wandererBase(c, { bob: 0, stride: 0, sway: 0 })),
  frame((c) => wandererBase(c, { bob: 1, stride: 0, sway: 1 })),
  frame((c) => wandererBase(c, { bob: 0, stride: 1, sway: 2 })),
  frame((c) => wandererBase(c, { bob: -1, stride: 0, sway: 1 })),
  frame((c) => wandererBase(c, { bob: 0, stride: -1, sway: 2 })),
  frame((c) => wandererBase(c, { bob: -1, stride: 0, sway: 0 })),
  frame((c) => wandererBase(c, { bob: -4, air: true, sway: 3 })),
  frame((c) => wandererBase(c, { bob: 2, stride: 0, sway: -1 })),
  frame((c) => wandererBase(c, { bob: 0, sway: 1, recoil: 1, muzzle: true })),
  frame((c) => wandererBase(c, { bob: 0, sway: 0, recoil: 0, muzzle: false }))
);

// ============================================================================
// CONCEPT 3: AETHER ARTIFICER (38px tall, broad heroic armored vanguard,
// dorsal Twin-Cell Aether Reactor Pack, amber goggles, heavy Pulse Cannon)
// ============================================================================
function artificerBase(c, pose) {
  const bob = pose.bob || 0;
  const stride = pose.stride || 0;
  const air = pose.air || false;
  const cx = 23;
  const y0 = 14 + bob;

  // Short utility ochre capelet tucked under dorsal pack
  c.poly([cx - 5, y0 + 10, cx - 14, y0 + 19, cx - 8, y0 + 23, cx - 3, y0 + 16], "r");

  // Dorsal Twin-Cell Aether Reactor Pack rising cleanly behind shoulders
  c.rect(cx - 10, y0 + 6, 7, 14, "B");
  c.hline(cx - 10, y0 + 6, 7, "y");
  c.rect(cx - 9, y0 + 8, 2, 9, "c");
  c.rect(cx - 6, y0 + 8, 2, 9, "C");
  c.px(cx - 9, y0 + 10, "W");
  c.wire(cx - 6, y0 + 18, cx + 3, y0 + 19, 2, "y");

  // Legs with cleanly separated armored greaves across full stride
  const bX = cx - 2 - stride * 4;
  const fX = cx + 2 + stride * 4;
  if (air) {
    c.rect(cx - 5, y0 + 21, 5, 5, "n");
    c.rect(cx - 6, y0 + 25, 6, 6, "m");
    c.rect(cx + 2, y0 + 20, 5, 5, "N");
    c.rect(cx + 3, y0 + 24, 6, 6, "M");
  } else {
    c.rect(bX - 1, y0 + 21, 4, 6, "n");
    c.rect(bX - 2, y0 + 26, 6, 8, "m");
    c.hline(bX - 2, y0 + 33, 6, "b");
    c.rect(fX, y0 + 21, 4, 6, "N");
    c.rect(fX, y0 + 26, 6, 8, "M");
    c.hline(fX, y0 + 26, 5, "y");
    c.hline(fX, y0 + 33, 6, "B");
  }

  // Broad articulated chestplate + twin pauldrons
  c.rect(cx - 5, y0 + 9, 12, 13, "M");
  c.rect(cx - 3, y0 + 11, 8, 7, "N");
  c.circ(cx + 1, y0 + 14, 2, "c");
  c.px(cx + 1, y0 + 14, "W");
  c.hline(cx - 5, y0 + 20, 12, "B");
  c.rect(cx - 7, y0 + 8, 5, 5, "m");
  c.hline(cx - 7, y0 + 8, 5, "M");
  c.rect(cx + 4, y0 + 8, 5, 5, "m");
  c.hline(cx + 4, y0 + 8, 5, "y");

  // Head + spiky dark hair + glowing amber brass goggles on forehead
  c.rect(cx - 3, y0 + 1, 8, 7, "s");
  c.hline(cx - 3, y0 + 7, 8, "S");
  c.poly([cx - 5, y0 + 3, cx - 4, y0 - 2, cx + 1, y0 - 4, cx + 5, y0 - 2, cx + 6, y0 + 1, cx - 1, y0 + 2], "h");
  c.rect(cx - 1, y0, 7, 3, "B");
  c.rect(cx + 1, y0 + 1, 2, 2, "y");
  c.rect(cx + 4, y0 + 1, 2, 2, "y");
  c.px(cx + 4, y0 + 4, "k");

  // Underslung heavy Pulse Cannon / Gauntlet
  const rec = pose.recoil || 0;
  const gx = cx + 2 - rec;
  const gy = y0 + 14;
  c.rect(gx, gy, 13, 6, "N");
  c.rect(gx + 1, gy + 1, 10, 2, "m");
  c.rect(gx + 3, gy + 3, 7, 2, "c");
  c.rect(gx + 12, gy - 1, 3, 8, "B");
  if (pose.muzzle) {
    c.poly([gx + 15, gy + 1, gx + 22, gy - 1, gx + 20, gy + 3, gx + 22, gy + 6, gx + 15, gy + 4], "c");
    c.hline(gx + 15, gy + 2, 4, "W");
  }
}

anim("artificer_bench", { w: 46, h: 54, outline: "k", fps: 10 },
  frame((c) => artificerBase(c, { bob: 0, stride: 0 })),
  frame((c) => artificerBase(c, { bob: 1, stride: 0 })),
  frame((c) => artificerBase(c, { bob: 0, stride: 1 })),
  frame((c) => artificerBase(c, { bob: -1, stride: 0 })),
  frame((c) => artificerBase(c, { bob: 0, stride: -1 })),
  frame((c) => artificerBase(c, { bob: -1, stride: 0 })),
  frame((c) => artificerBase(c, { bob: -4, air: true })),
  frame((c) => artificerBase(c, { bob: 2, stride: 0 })),
  frame((c) => artificerBase(c, { bob: 0, recoil: 2, muzzle: true })),
  frame((c) => artificerBase(c, { bob: 0, recoil: 0, muzzle: false }))
);
