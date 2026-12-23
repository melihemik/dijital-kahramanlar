// Oyunun modellerinden sitedeki adaları kurar: ../uc-boyut/modeller.js
// Her adanın süsleri tek örgüde birleşir, zemin hepsinde ortaktır. Parlaklık, köşe renginin alfa kanalında taşınır;
// böylece her ada tek malzemeyle, iki üç çizimde ekrana gelir.
import { Document, NodeIO } from "@gltf-transform/core";
import { ALL_EXTENSIONS } from "@gltf-transform/extensions";
import { dedup, meshopt, prune, simplifyPrimitive, weldPrimitive } from "@gltf-transform/functions";
import { MeshoptDecoder, MeshoptEncoder, MeshoptSimplifier } from "meshoptimizer";
import { writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import sharp from "sharp";

const HERE = fileURLToPath(new URL(".", import.meta.url));
const MODELS = HERE + "../../godot/assets/models/";
await Promise.all([MeshoptDecoder.ready, MeshoptEncoder.ready, MeshoptSimplifier.ready]);
const io = new NodeIO().registerExtensions(ALL_EXTENSIONS).registerDependencies({ "meshopt.decoder": MeshoptDecoder, "meshopt.encoder": MeshoptEncoder });

// Alfa: 1 mat … 0.25 parlak, 0 ışıklı
const SHINE = { matte: 1, leaf: 0.92, cloth: 0.9, drape: 0.9, satin: 0.62, metal: 0.36, gloss: 0.28, shine: 0.28, face: 0.28, emit: 0 };
const P = { red: "#ff5a6e", blue: "#2f9dff", gold: "#ffc21f", green: "#35c95f", purple: "#9a5cff", pink: "#ff7eb6" };

// [model, x, y, z, y ekseninde derece, ölçek, { renk, kalan, x, z }]; "yuzen" parçalar havada salınır.
const ISLANDS = {
  balloon: { sabit: [["tent_b", 0.75, 0, -0.75, -14, 1.15], ["gift", -0.3, 0, 0.55, 20, 0.9], ["flower_a", 1.75, 0, 0.8, 0, 1.4], ["bush_a", 1.7, 0, -0.9, 0, 0.7]],
    yuzen: [["balloon", -1.3, 2.5, -0.9, 0, 0.95, { renk: P.red }], ["balloon", -0.75, 3.1, -1.1, 0, 0.95, { renk: P.gold }], ["balloon", -1.75, 3.2, -1.2, 0, 0.9, { renk: P.blue }]] },
  doctor: { sabit: [["clinic", 0.45, 0, -0.85, 0, 0.9], ["bush_b", 1.75, 0, 0.35, 0, 0.8], ["pal_phone", 0.75, 0.2, 0.8, -12, 0.62]], yuzen: [["tool_bandage", -1.55, 2.6, -0.4, -20, 1]] },
  maze: { sabit: [["tower_b", 1.55, 0, -0.7, -12, 0.75], ["tower_c", 0.3, 0, -1.1, 8, 0.95], ["lamp_post", -0.6, 0, -0.6, 0, 0.7]],
    yuzen: [["virus_chase", 0.8, 0.45, 0.75, -18, 1.05], ["virus_corner", -1.55, 2.5, -0.5, 24, 0.9]] },
  secret: { sabit: [["vault", 0.6, 0.38, -0.5, -8, 0.85], ["coin", 1.7, 0.08, 0.95, 0, 0.6, { x: 90 }], ["coin", 1.35, 0.08, 1.25, 0, 0.6, { x: 90 }], ["coin", 1.5, 0.18, 1.05, 0, 0.6, { x: 90 }], ["bush_a", -1.4, 0, -1, 0, 0.8]], yuzen: [["star", -1.3, 2.6, -0.4, 0, 1.1]] },
  worm: { sabit: [["tree_apple", 1.35, 0, -1.1, 0, 0.9], ["sunflower", -1.5, 0, -0.9, 10, 1.2], ["worm_head", 0.05, 0, 0.55, -14, 0.95], ["worm_seg", 0.72, 0, 0.5, 90, 0.95], ["worm_seg", 1.3, 0, 0.65, 90, 0.9], ["worm_tail", 1.82, 0, 0.45, 90, 0.9], ["mushroom", -0.4, 0, -1.3, 0, 1.3]], yuzen: [] },
  door: { sabit: [["door_house", 0.45, 0, -0.9, 0, 0.44], ["bush_b", -1.7, 0, -0.5, 0, 0.8], ["flower_a", 1.5, 0, 0.8, 0, 1.4], ["flower_a", 1.85, 0, 0.45, 60, 1.2]], yuzen: [] },
  tower: { sabit: [["toy_blocks", 0.6, 0, -0.1, -10, 2.1], ["tree_b", -1.35, 0, -1.2, 0, 0.75], ["bush_a", 1.75, 0, 0.7, 0, 0.65]], yuzen: [["claw", 0.6, 2.75, -0.1, 0, 0.95]] },
  match: { sabit: [["toy_cabinet", 0.75, 0, -1, 0, 0.8], ["teddy", 1.55, 0, 0.55, -22, 0.9]], yuzen: [["card", 0.1, 0.8, 0.6, 192, 0.85, { z: 8 }], ["card", -1.35, 2.5, -0.6, 196, 0.85, { z: -8 }]] },
  trap: { sabit: [["pal_laptop", 0.7, 0.2, -0.5, -12, 1.15], ["bush_b", -1.5, 0, -0.9, 0, 0.8]], yuzen: [["popup_bad", 1.35, 2.35, 0.1, -14, 0.82], ["popup", -1.15, 2.75, -0.5, 18, 0.62]] },
  bridge: { sabit: [["lighthouse", 1.2, 0, -0.9, 0, 0.88], ["palm_a", -1.2, 0, -1.1, 150, 0.95], ["chest", 0.45, 0, 0.55, -14, 0.95], ["starfish", 1.6, 0.02, 1, 0, 0.9]], yuzen: [] },
  photo: { sabit: [["camera_toy", 0.7, 0, -0.1, -14, 1.1], ["pine", 1.8, 0, -1.2, 0, 0.75], ["tree_a", -1.35, 0, -1.2, 0, 0.62]], yuzen: [] },
  dance: { sabit: [["boombox", 0.55, 0, -0.75, -6, 0.98], ["dance_pad", 0.15, 0, 0.75, 0, 0.42, { renk: P.pink }], ["dance_pad", 1.15, 0, 0.75, 0, 0.42, { renk: P.gold }]], yuzen: [["star", -1.45, 2.6, -0.4, 0, 0.9]] },
  cup: { sabit: [["magic_table", 0.65, 0, -0.35, 0, 0.36], ["magic_cup", -0.35, 0.42, -0.35, 0, 0.6], ["magic_cup", 0.65, 0.42, -0.35, 0, 0.6], ["magic_cup", 1.65, 0.42, -0.35, 0, 0.6], ["magic_hat", -1.3, 0, -1, 0, 0.8]], yuzen: [["golden_key", 0.65, 1.7, -0.3, -20, 1]] },
  puzzle: { sabit: [["puzzle_frame", 0.6, 1.5, -0.6, 0, 0.4, { x: 82 }], ["resim", 0.6, 1.5, -0.55, 0, 2.3, { x: -8 }], ["paint_set", 1.2, 0, 0.75, -14, 0.9], ["crayons", -1.6, 0.1, -0.5, 30, 0.6]], yuzen: [] },
};

const linear = (v) => (v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4);
const hex = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16) / 255);
const cache = new Map();

async function parts(name, keep) {
  const key = name + keep;
  if (cache.has(key)) return cache.get(key);
  const doc = await io.read(MODELS + name + ".glb");
  const list = [];
  for (const node of doc.getRoot().listNodes()) {
    if (!node.getMesh()) continue;
    for (const prim of node.getMesh().listPrimitives()) {
      const kind = prim.getMaterial().getName().slice(2);
      const face = node.getName() === "Face" && name === "hero_a";
      if (!face) prim.setAttribute("TEXCOORD_0", null);
      weldPrimitive(prim, {});
      simplifyPrimitive(prim, { simplifier: MeshoptSimplifier, ratio: face ? 1 : keep, error: 0.004, lockBorder: false });
      const read = (s) => { const a = prim.getAttribute(s); if (!a) return null; const e = []; return Array.from({ length: a.getCount() }, (_, i) => [...a.getElement(i, e)]); };
      list.push({ node: node.getName(), kind, matrix: node.getWorldMatrix(), translation: node.getTranslation(), parent: node.getParentNode()?.getName(),
        pos: read("POSITION"), nor: read("NORMAL"), col: read("COLOR_0"), uv: read("TEXCOORD_0"), idx: [...prim.getIndices().getArray()] });
    }
  }
  cache.set(key, list);
  return list;
}

// Yapboz resmi: dokusuz, küçük kareler hâlinde köşe renkleriyle
async function picture() {
  const n = 44;
  const { data } = await sharp(HERE + "../../godot/assets/images/puzzles/a1.png").resize(n + 1, n + 1).removeAlpha().raw().toBuffer({ resolveWithObject: true });
  const p = { node: "Resim", kind: "satin", matrix: [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1], pos: [], nor: [], col: [], idx: [] };
  for (let y = 0; y <= n; y++) for (let x = 0; x <= n; x++) {
    p.pos.push([x / n - 0.5, 0.5 - y / n, 0]); p.nor.push([0, 0, 1]);
    p.col.push([0, 1, 2].map((c) => data[(y * (n + 1) + x) * 3 + c] / 255));
    if (x < n && y < n) { const i = y * (n + 1) + x; p.idx.push(i, i + n + 1, i + 1, i + 1, i + n + 1, i + n + 2); }
  }
  return [p];
}

const apply = (m, [x, y, z], w) => [0, 1, 2].map((i) => m[i] * x + m[4 + i] * y + m[8 + i] * z + m[12 + i] * w);
const D = Math.PI / 180;
function turn([x, y, z], rx, ry, rz) {
  [x, y] = [x * Math.cos(rz) - y * Math.sin(rz), x * Math.sin(rz) + y * Math.cos(rz)];
  [y, z] = [y * Math.cos(rx) - z * Math.sin(rx), y * Math.sin(rx) + z * Math.cos(rx)];
  return [x * Math.cos(ry) + z * Math.sin(ry), y, -x * Math.sin(ry) + z * Math.cos(ry)];
}

const out = new Document();
const buffer = out.createBuffer();
const scene = out.createScene("Site");
const material = out.createMaterial("boya").setRoughnessFactor(0.6).setMetallicFactor(0);
const report = [];

function build(name, pieces, parent, withUv) {
  const pos = [], nor = [], col = [], uv = [], idx = [];
  for (const { part, at = [0, 0, 0], rot = [0, 0, 0], scale = 1, tint, local } of pieces) {
    const base = pos.length / 3;
    part.pos.forEach((v, i) => {
      const p = turn((local ? v : apply(part.matrix, v, 1)).map((c) => c * scale), ...rot);
      const n = turn(local ? part.nor[i] : apply(part.matrix, part.nor[i], 0), ...rot);
      const len = Math.hypot(...n) || 1;
      pos.push(...p.map((c, k) => c + at[k])); nor.push(...n.map((c) => c / len));
      const c = part.col[i];
      col.push(...[0, 1, 2].map((k) => linear(c[k]) * (tint ? linear(tint[k]) : 1)), SHINE[part.kind] ?? 0.62);
      if (withUv) uv.push(...part.uv[i]);
    });
    idx.push(...part.idx.map((i) => i + base));
  }
  const prim = out.createPrimitive().setMaterial(material);
  const add = (s, type, arr) => prim.setAttribute(s, out.createAccessor().setType(type).setArray(arr).setBuffer(buffer));
  add("POSITION", "VEC3", new Float32Array(pos)); add("NORMAL", "VEC3", new Float32Array(nor)); add("COLOR_0", "VEC4", new Float32Array(col));
  if (withUv) add("TEXCOORD_0", "VEC2", new Float32Array(uv));
  prim.setIndices(out.createAccessor().setType("SCALAR").setArray(new Uint32Array(idx)).setBuffer(buffer));
  const node = out.createNode(name).setMesh(out.createMesh(name).addPrimitive(prim));
  (parent ?? scene).addChild(node);
  report.push(`${name} ${idx.length / 3}`);
  return node;
}

// Kahraman: eklemleri ayrı kalır
const hero = await parts("hero_a", 0.42);
const joints = new Map();
for (const name of ["Body", "Head", "ArmL", "ArmR", "LegL", "LegR", "Cape", "Collar", "Crown", "Face"]) {
  const own = hero.filter((p) => p.node === name);
  // Örgü alt düğümde durur: sıkıştırma onun yerini ve ölçeğini değiştirir, eklem olduğu gibi kalır.
  const node = out.createNode(name).setTranslation(own[0].translation);
  (joints.get(own[0].parent) ?? scene).addChild(node);
  build("Bit" + name, own.map((part) => ({ part, local: true })), node, name === "Face");
  joints.set(name, node);
}

const ground = (await parts("island_m", 0.4)).map((part) => ({ part: { ...part, pos: part.pos.map(([x, y, z]) => [x, y < 0 ? y * 0.6 : y, z]) }, scale: 0.7, at: [0, -0.02, 0] }));
build("Zemin", ground); // bütün adalar aynı zemini paylaşır
for (const [id, island] of Object.entries(ISLANDS)) {
  for (const [group, items] of Object.entries(island)) {
    const pieces = [];
    for (const [model, x, y, z, yaw, scale, extra = {}] of items) {
      const list = model === "resim" ? await picture() : await parts(model, extra.kalan ?? 0.17);
      for (const part of list) pieces.push({ part, at: [x, y, z], rot: [(extra.x ?? 0) * D, yaw * D, (extra.z ?? 0) * D], scale, tint: extra.renk && hex(extra.renk) });
    }
    if (pieces.length) build(`${id}_${group}`, pieces);
  }
}

await out.transform(dedup(), prune({ keepAttributes: true }), meshopt({ encoder: MeshoptEncoder, level: "high", quantizePosition: 12, quantizeNormal: 8, quantizeColor: 8 }));
const glb = await io.writeBinary(out);
writeFileSync(HERE + "../uc-boyut/modeller.js", `// araclar/modeller.mjs üretir.\nwindow.SITE_MODELLERI="${Buffer.from(glb).toString("base64")}";\n`);
console.log(report.join(", "), `\n${(glb.length / 1024) | 0} KB`);
