// Bit'in site yolculuğu: sayfa kaydıkça oyundan oyuna zıplar. three.js ile çizilir.
//
// Hafif kalması için:
// - three.js ve modeller sayfa açıldıktan sonra yüklenir.
// - Yalnızca ekrandaki adalar çizilir; her ada iki üç çizimdir.
// - Hareket yokken saniyede 30 kare çizilir, ekranda 3B yoksa hiç çizilmez.
// - Cihaz zorlanırsa çözünürlük kendiliğinden düşer.
(() => {
  "use strict";
  const root = document.documentElement;
  if (!root.classList.contains("uc-boyut")) return;

  const layer = document.getElementById("sahne");
  const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;
  const EDGE = 0.18; // tuvalin ekrandan taşan payı (hızlı kaydırmada kenar boş kalmasın)
  const TILT = 0.3;
  const STAND = { x: -0.72, z: 1.28 }; // robotun adadaki yeri

  const load = (src) => new Promise((done, fail) => {
    const s = document.createElement("script");
    s.src = src; s.onload = done; s.onerror = fail;
    document.head.append(s);
  });
  const giveUp = () => { layer.replaceChildren(); root.classList.remove("uc-boyut"); };
  const begin = () => Promise.all([load("uc-boyut/three.js"), load("uc-boyut/modeller.js")]).then(start).catch((e) => { console.error(e); giveUp(); });
  if (document.readyState === "complete") begin(); else addEventListener("load", begin, { once: true });

  const clamp = (v, a, b) => Math.min(b, Math.max(a, v));
  const mix = (a, b, t) => a + (b - a) * t;
  const smooth = (t) => t * t * (3 - 2 * t);
  const popped = (t) => 1 + 2.4 * (t - 1) ** 3 + 1.4 * (t - 1) ** 2; // hafif taşarak büyür

  async function start() {
    const T = window.THREE;
    const renderer = new T.WebGLRenderer({ alpha: true, antialias: true, powerPreference: "low-power" });
    renderer.setClearColor(0, 0);
    const canvas = renderer.domElement;
    const scene = new T.Scene();
    const camera = new T.OrthographicCamera(0, 1, 0, -1, -4000, 4000);
    let ratio = Math.min(devicePixelRatio || 1, innerWidth < 740 ? 2 : 1.75);

    // ------------------------------------------------------------- ışık ve malzeme
    scene.add(new T.HemisphereLight("#ffffff", "#b9a4e6", 1.55));
    const sun = new T.DirectionalLight("#fff3dc", 2.3);
    sun.position.set(-0.5, 1, 0.9);
    scene.add(sun);
    scene.environment = sky(T, renderer);
    scene.environmentIntensity = 0.42;

    const paint = new T.MeshStandardMaterial({ vertexColors: true });
    paint.onBeforeCompile = (shader) => {
      shader.fragmentShader = shader.fragmentShader
        .replace("#include <roughnessmap_fragment>", "float roughnessFactor = mix(0.12, 0.95, vColor.a);")
        .replace("#include <emissivemap_fragment>", "float glow = 1.0 - smoothstep(0.02, 0.10, vColor.a); totalEmissiveRadiance += diffuseColor.rgb * glow; diffuseColor.rgb *= 1.0 - glow;")
        .replace("#include <opaque_fragment>", "float rim = pow(1.0 - saturate(dot(normal, normalize(vViewPosition))), 3.0); outgoingLight += diffuseColor.rgb * rim * 0.45;\n#include <opaque_fragment>");
    };
    const face = faceMaterial(T);

    // ------------------------------------------------------------- modeller
    const bytes = Uint8Array.from(atob(window.SITE_MODELLERI), (c) => c.charCodeAt(0));
    window.SITE_MODELLERI = null;
    const gltf = await new T.GLTFLoader().setMeshoptDecoder(T.MeshoptDecoder).parseAsync(bytes.buffer, "");
    const parts = {};
    gltf.scene.traverse((o) => {
      parts[o.name] = o;
      if (o.isMesh) o.material = o.name === "BitFace" ? face.material : paint;
    });

    const bit = new T.Group(); // ekrandaki yer
    const spin = new T.Group(); // takla ve dönüş (gövdenin ortasından)
    const rig = new T.Group(); // esneme
    bit.rotation.x = TILT;
    spin.position.y = 0.85;
    rig.position.y = -0.85;
    rig.add(parts.Body);
    spin.add(rig);
    bit.add(spin);
    scene.add(bit);
    const rest = {};
    for (const n of ["Body", "Head", "ArmL", "ArmR", "LegL", "LegR", "Cape", "Crown"]) rest[n] = parts[n].position.clone();

    const shade = blob(T);
    scene.add(shade);
    const sparks = confetti(T);
    scene.add(sparks.mesh);

    // ------------------------------------------------------------- duraklar
    const stops = [...document.querySelectorAll("[data-durak], [data-ada]")].filter((el) => el.offsetParent).map((el) => {
      const id = el.dataset.ada;
      const stop = { el, id, x: 0, y: 0, u: 1, shown: 0, push: 0, speed: 0, seed: Math.random() * 9, card: el.closest(".step")?.querySelector(".game") ?? (el.tagName === "IMG" ? el : null) };
      if (id) {
        stop.group = new T.Group();
        stop.group.rotation.x = TILT;
        stop.group.visible = false;
        stop.group.add(parts[id + "_sabit"], parts.Zemin.clone());
        stop.air = parts[id + "_yuzen"];
        if (stop.air) { const g = new T.Group(); g.add(stop.air); stop.air = g; stop.group.add(g); }
        scene.add(stop.group);
      }
      return stop;
    });

    let W = 0, H = 0, view = 0, bodyH = 0, unit = 80;
    function measure() {
      const width = root.clientWidth;
      const box = layer.getBoundingClientRect();
      bodyH = box.height;
      // Telefonda adres çubuğu gizlenince tuval yeniden kurulmasın: yükseklik yalnızca büyürse değişir.
      if (width !== W || innerHeight > view) {
        W = width; view = innerHeight; H = Math.min(bodyH, Math.ceil(view * (1 + 2 * EDGE)));
        resize();
      }
      unit = clamp(W * 0.075, 50, 80);
      for (const s of stops) {
        const r = s.el.getBoundingClientRect();
        const top = r.top - box.top;
        if (s.id) {
          s.u = unit * 1.04;
          s.cx = r.left + r.width / 2;
          s.cy = top + r.height * 0.66;
          s.x = s.cx + STAND.x * s.u;
          s.y = s.cy + STAND.z * s.u * Math.sin(TILT);
        } else {
          s.u = unit;
          s.x = r.left + r.width * Number(s.el.dataset.durak);
          s.y = s.el.tagName === "IMG" ? top + 3 : top + r.height - 6;
        }
      }
      wake();
    }
    function resize() {
      renderer.setPixelRatio(ratio);
      renderer.setSize(W, H);
    }

    // ------------------------------------------------------------- robot
    let at = -1, from = null, to = 0, clock = 0, length = 0.7, landed = 9, hops = 0, flip = 0, time = 0;
    const pos = { x: 0, y: 0, u: 80, lift: 0 };
    const look = { x: 0, y: 0, tx: 0, ty: 0, until: 0 };
    let yaw = 0;

    function goal() {
      const seen = scrollY;
      if (seen + innerHeight > bodyH - 30) return stops.length - 1;
      const focus = seen + innerHeight * 0.64;
      let best = 0;
      stops.forEach((s, i) => { if (Math.abs(s.y - focus) < Math.abs(stops[best].y - focus)) best = i; });
      if (at >= 0 && best !== at && Math.abs(stops[at].y - focus) - Math.abs(stops[best].y - focus) < 36) return at;
      return best;
    }

    function hop(next) {
      const s = stops[next];
      const seen = scrollY;
      // Çok geride kaldıysa ekranın hemen dışından gelir; kimse beklemez.
      from = { x: pos.x, y: clamp(pos.y, seen - 120, seen + innerHeight + 260), u: pos.u };
      if (at < 0) from = { x: s.x, y: s.y - innerHeight * 0.9, u: s.u };
      to = next; clock = 0; hops++;
      const far = Math.hypot(s.x - from.x, s.y - from.y);
      length = clamp(0.5 + far / 2200, 0.55, 0.95);
      flip = at >= 0 && hops % 3 === 0 ? 1 : 0;
      at = -2;
    }

    function land() {
      const s = stops[to];
      at = to; landed = 0; from = null;
      s.speed += 9;
      sparks.burst(s.x, s.y, s.u);
      if (s.card) {
        s.card.classList.remove("kondu");
        void s.card.offsetWidth;
        s.card.classList.add("kondu");
      }
    }

    function moveBit(step) {
      const want = goal();
      if (calm) { at = to = want; landed = 9; Object.assign(pos, { x: stops[want].x, y: stops[want].y, u: stops[want].u, lift: 0 }); }
      else if (at !== -2 && want !== at) hop(want);
      let t = 1;
      if (at === -2) {
        const s = stops[to];
        clock += step;
        t = clamp(clock / length, 0, 1);
        const height = 70 + 0.22 * Math.abs(s.y - from.y) + 0.12 * Math.abs(s.x - from.x);
        pos.x = mix(from.x, s.x, t);
        pos.u = mix(from.u, s.u, t);
        pos.lift = 4 * height * t * (1 - t);
        pos.y = mix(from.y, s.y, t);
        if (t >= 1) land();
      }
      if (at >= 0) {
        const s = stops[at];
        landed += step;
        pos.x = s.x; pos.u = s.u; pos.lift = 0;
        pos.y = s.y + s.push * s.u * 0.05;
      }

      const air = at === -2;
      const side = air ? clamp((stops[to].x - from.x) / 260, -1, 1) : at >= 0 && stops[at].id ? 0.3 : 0;
      yaw += (side * (air ? 0.95 : 0.8) - yaw) * Math.min(1, step * 9);
      bit.position.set(pos.x, -(pos.y - pos.lift), air ? 700 : 420);
      bit.scale.setScalar(pos.u);
      spin.rotation.set(flip && air ? smooth(clamp((t - 0.12) / 0.76, 0, 1)) * Math.PI * 2 : 0, yaw, 0, "YXZ");
      pose(air, t);

      shade.visible = !air || t > 0.8 || t < 0.12;
      const s = stops[air ? to : at];
      shade.position.set(s.x, -(s.y + (air ? 0 : s.push * s.u * 0.05)) + 1, 400);
      shade.scale.set(s.u * 0.62, s.u * 0.2, 1);
      shade.material.opacity = air ? clamp((t - 0.8) * 5, 0, 1) * 0.3 : 0.3;
      if (air && t < 0.8) shade.visible = false;
    }

    // Duruşlar oyundaki Hero betiğinin aynısı: soluk alma, zıplama, inişte çökme, el sallama.
    function pose(air, t) {
      const set = (n, x, y, z, dy = 0) => { parts[n].rotation.set(x, y, z); parts[n].position.copy(rest[n]); parts[n].position.y += dy; };
      const b = calm ? 0 : Math.sin(time * 2.5);
      let squash = 1 + 0.014 * b;
      if (air) {
        squash = 1 + 0.1 * Math.sin(clamp(t * 1.4, 0, 1) * Math.PI);
        const wave = Math.sin(time * 24) * 0.12;
        set("Body", 0.1, 0, 0); set("Head", -0.14, 0, 0);
        set("ArmL", -0.1, -0.4, 1.95 + wave); set("ArmR", -0.1, 0.4, -1.95 - wave);
        set("LegL", -0.85, 0, 0.12, 0.06); set("LegR", 0.35, 0, -0.12);
        set("Cape", 0.75 + 0.1 * Math.sin(time * 18), 0, 0);
        set("Crown", 0.25 * Math.sin(time * 14), 0, 0);
      } else {
        const k = clamp(landed / 0.36, 0, 1);
        const dip = Math.sin(k * Math.PI) * (1 - 0.35 * k);
        const sway = calm ? 0 : Math.sin(time * 1.25);
        // Son durakta ve ilk durakta el sallar.
        const greet = !calm && (at === stops.length - 1 || at === 0) ? smooth(clamp((landed - 0.4) * 3, 0, 1)) : 0;
        squash -= 0.2 * dip;
        set("Body", 0.18 * dip, 0.05 * sway, 0.022 * sway + 0.04 * greet);
        set("Head", -0.02 + 0.03 * b + look.y * 0.1, look.x * 0.3, 0.04 * sway - 0.08 * greet);
        set("ArmL", 0.2 * dip, 0, 0.12 + 0.03 * b + 0.75 * dip);
        set("ArmR", 0.2 * dip, 0.55 * greet, mix(-0.12 - 0.03 * b - 0.75 * dip, -2 + 0.32 * Math.sin(time * 9), greet));
        set("LegL", -0.18 * dip, 0, -0.022 * sway); set("LegR", -0.18 * dip, 0, -0.022 * sway);
        const ring = Math.exp(-landed * 5) * Math.cos(landed * 17);
        set("Cape", 0.05 + 0.45 * Math.max(0, ring) + 0.02 * b, 0, 0.03 * sway);
        set("Crown", 0.35 * ring, 0, 0.05 * sway);
      }
      const wide = 1 / Math.sqrt(squash);
      rig.scale.set(wide, squash, wide);
      face.update(time, look, air ? 1 : clamp(1.6 - landed, 0, 1), calm);
    }

    addEventListener("pointermove", (e) => {
      look.tx = clamp((e.clientX - pos.x) / 420, -1, 1);
      look.ty = clamp((e.clientY + scrollY - pos.y + pos.u) / 420, -1, 1);
      look.until = time + 2.5;
    }, { passive: true });

    // ------------------------------------------------------------- adalar
    function moveIslands(step, top) {
      let busy = false;
      for (const s of stops) {
        s.speed += (-s.push * 170 - s.speed * 9) * step;
        s.push += s.speed * step;
        if (!s.group) continue;
        const reach = s.u * 3.6;
        const inside = s.cy + reach > top && s.cy - reach * 1.35 < top + H;
        const near = s.cy - reach * 0.4 < scrollY + innerHeight;
        if (near && inside && s.shown < 1) { s.shown = calm ? 1 : Math.min(1, s.shown + step / 0.6); busy = true; }
        s.group.visible = inside && s.shown > 0;
        if (!s.group.visible) continue;
        const float = calm ? 0 : Math.sin(time * 1.1 + s.seed);
        s.group.position.set(s.cx, -(s.cy + s.push * s.u * 0.05), 0);
        s.group.scale.setScalar(Math.max(0.001, s.u * popped(s.shown)));
        s.group.rotation.y = 0.05 * float - s.push * 0.012;
        if (s.air) s.air.position.y = 0.09 * Math.sin(time * 1.6 + s.seed) * (calm ? 0 : 1);
      }
      return busy;
    }

    // ------------------------------------------------------------- döngü
    let handle = 0, last = 0, lively = 0, slow = 0, counted = 0;
    function wake() {
      lively = performance.now() + 350;
      if (!handle) { last = 0; handle = requestAnimationFrame(frame); }
    }
    function frame(now) {
      handle = requestAnimationFrame(frame);
      const quiet = now > lively && at !== -2;
      if (quiet && last && now - last < 31) return;
      const gap = last ? now - last : 16;
      last = now;
      if (!quiet) adapt(gap);
      const step = Math.min(gap / 1000, 0.05);
      time += step;
      if (time > look.until) look.tx = look.ty = 0;
      look.x += (look.tx - look.x) * Math.min(1, step * 7);
      look.y += (look.ty - look.y) * Math.min(1, step * 7);

      const top = clamp(Math.round(scrollY - view * EDGE), 0, Math.max(0, bodyH - H));
      moveBit(step);
      if (moveIslands(step, top)) lively = now + 200;
      if (sparks.update(step)) lively = now + 200;
      camera.right = W; camera.top = -top; camera.bottom = -(top + H);
      camera.updateProjectionMatrix();
      canvas.style.transform = `translate3d(0,${top}px,0)`;
      renderer.render(scene, camera);
      if (calm && quiet) { cancelAnimationFrame(handle); handle = 0; }
    }
    // Art arda yavaş kareler gelirse çözünürlüğü düşürür.
    function adapt(gap) {
      if (gap > 100) return;
      slow += gap; counted++;
      if (counted < 45) return;
      if (slow / counted > 24 && ratio > 0.8) { ratio = Math.max(0.8, ratio * 0.8); resize(); }
      slow = counted = 0;
    }

    canvas.addEventListener("webglcontextlost", () => { cancelAnimationFrame(handle); handle = 1; giveUp(); });
    layer.append(canvas);
    measure();
    await renderer.compileAsync(scene, camera);
    new ResizeObserver(measure).observe(document.body);
    addEventListener("resize", measure, { passive: true });
    addEventListener("scroll", wake, { passive: true });
    document.addEventListener("visibilitychange", () => {
      if (document.hidden) { cancelAnimationFrame(handle); handle = 0; } else wake();
    });
  }

  // Parlak yüzeylere yansıyan yumuşak stüdyo göğü
  function sky(T, renderer) {
    const c = document.createElement("canvas");
    c.width = 64; c.height = 64;
    const g = c.getContext("2d");
    const fade = g.createLinearGradient(0, 0, 0, 64);
    [[0, "#ffffff"], [0.42, "#bfe4ff"], [0.52, "#ffe9d6"], [1, "#a78fd8"]].forEach(([p, col]) => fade.addColorStop(p, col));
    g.fillStyle = fade; g.fillRect(0, 0, 64, 64);
    g.fillStyle = "#fff"; g.fillRect(6, 8, 14, 14); g.fillRect(38, 10, 9, 12);
    const dome = new T.Mesh(new T.SphereGeometry(10, 24, 16), new T.MeshBasicMaterial({ map: new T.CanvasTexture(c), side: T.BackSide }));
    const world = new T.Scene();
    world.add(dome);
    const maker = new T.PMREMGenerator(renderer);
    const map = maker.fromScene(world, 0.02).texture;
    maker.dispose();
    return map;
  }

  function blob(T) {
    const c = document.createElement("canvas");
    c.width = c.height = 64;
    const g = c.getContext("2d");
    const fade = g.createRadialGradient(32, 32, 4, 32, 32, 32);
    fade.addColorStop(0, "#1b1140"); fade.addColorStop(1, "#1b114000");
    g.fillStyle = fade; g.fillRect(0, 0, 64, 64);
    return new T.Mesh(new T.CircleGeometry(1, 28), new T.MeshBasicMaterial({ map: new T.CanvasTexture(c), transparent: true, depthWrite: false }));
  }

  // İnişte sıçrayan renkli pullar
  function confetti(T) {
    const N = 36, colors = ["#ffd23f", "#ff5fa3", "#4aa8ff", "#35d0a0", "#ffffff", "#9a5cff"];
    const mesh = new T.InstancedMesh(new T.CircleGeometry(1, 6), new T.MeshBasicMaterial(), N);
    const o = new T.Object3D(), bits = [];
    for (let i = 0; i < N; i++) {
      bits.push({ life: 0, x: 0, y: 0, vx: 0, vy: 0, r: 0, size: 0 });
      mesh.setColorAt(i, new T.Color(colors[i % colors.length]));
      o.scale.setScalar(0); o.updateMatrix(); mesh.setMatrixAt(i, o.matrix);
    }
    mesh.instanceMatrix.setUsage(T.DynamicDrawUsage);
    mesh.frustumCulled = false; mesh.visible = false;
    let next = 0;
    return {
      mesh,
      burst(x, y, u) {
        for (let i = 0; i < 12; i++) {
          const a = Math.PI * (0.08 + (0.84 * i) / 11);
          bits[next] = { life: 1, x, y: -y, vx: Math.cos(a) * u * (2 + Math.random() * 1.6), vy: Math.sin(a) * u * (1.2 + Math.random() * 2.4), r: Math.random() * 6, size: u * (0.045 + Math.random() * 0.05), g: u * 8 };
          next = (next + 1) % N;
        }
      },
      update(step) {
        let live = false;
        bits.forEach((b, i) => {
          if (b.life <= 0) return;
          b.life -= step * 1.5; b.vy -= b.g * step; b.x += b.vx * step; b.y += b.vy * step; b.r += step * 9;
          o.position.set(b.x, b.y, 900); o.rotation.set(b.r, b.r * 0.7, 0); o.scale.setScalar(b.size * clamp(b.life * 2.5, 0, 1)); o.updateMatrix();
          mesh.setMatrixAt(i, o.matrix); live = true;
        });
        mesh.visible = live;
        if (live) mesh.instanceMatrix.needsUpdate = true;
        return live;
      },
    };
  }

  // Oyundaki yüz ekranı (godot/shaders/face_screen.gdshader): gözler ve ağız formülle çizilir.
  function faceMaterial(T) {
    const uniforms = { blink: { value: 0 }, happy: { value: 0 }, look: { value: new T.Vector2() } };
    const material = new T.ShaderMaterial({
      uniforms,
      vertexShader: "varying vec2 vUv; void main() { vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }",
      fragmentShader: `
        varying vec2 vUv; uniform float blink, happy; uniform vec2 look;
        float box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r; }
        float seg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
        float curve(vec2 p, float w, float bend, float r) {
          float d = 10.0; vec2 a = vec2(-w, 0.0);
          for (int i = 1; i <= 8; i++) { float x = -w + 2.0 * w * float(i) / 8.0; vec2 b = vec2(x, bend * (1.0 - x * x / (w * w))); d = min(d, seg(p, a, b)); a = b; }
          return d - r;
        }
        float eye(vec2 p) {
          vec2 size = vec2(0.082, max(0.132 * mix(1.0, 0.07, blink), 0.018));
          return mix(box(p, size, min(size.x, size.y)), curve(p + vec2(0.0, 0.045), 0.092, 0.115, 0.030), happy);
        }
        float disc(vec2 p) { return 1.0 - smoothstep(-0.022, 0.022, length(p * vec2(0.85, 1.25)) - 0.052); }
        void main() {
          vec2 p = (vUv - 0.5) * vec2(1.455, 1.0); p.y = -p.y;
          float soft = max(fwidth(p.x) * 0.9, 0.0035);
          vec2 q = p - look * vec2(0.055, 0.045);
          float d = min(eye(q - vec2(-0.215, 0.075)), eye(q - vec2(0.215, 0.075)));
          vec2 m = q - vec2(0.0, -0.215);
          float wide = max(box(m, vec2(0.087, 0.073), 0.062), m.y - 0.03);
          d = min(d, mix(curve(q - vec2(0.0, -0.18), 0.088, -0.045, 0.021), wide, happy));
          float lit = 1.0 - smoothstep(-soft, soft, d);
          float halo = exp(-max(d, 0.0) * 13.0) * 0.2;
          float cheeks = max(disc(q - vec2(-0.37, -0.095)), disc(q - vec2(0.37, -0.095))) * (0.55 + 0.35 * happy);
          vec3 col = vec3(0.005, 0.010, 0.040) + vec3(0.202, 0.871, 1.0) * (lit + halo) * 1.15 + vec3(1.0, 0.159, 0.337) * cheeks * (1.0 - lit);
          col += vec3(0.10, 0.13, 0.22) * smoothstep(0.55, 1.0, (1.0 - vUv.y) * 0.7 + vUv.x * 0.45) ;
          gl_FragColor = vec4(col, 1.0);
          #include <colorspace_fragment>
        }`,
    });
    let nextBlink = 2, shut = 0, before = 0;
    return {
      material,
      update(time, look, joy, still) {
        const step = time - before; before = time;
        if (time > nextBlink && !still) { nextBlink = time + 1.8 + Math.random() * 2.8; shut = 1; }
        shut = Math.max(0, shut - step * 7.5);
        uniforms.blink.value = Math.sin(shut * Math.PI);
        uniforms.happy.value += ((joy > 0.4 ? 1 : 0) - uniforms.happy.value) * Math.min(1, step * 14);
        uniforms.look.value.set(look.x, -look.y);
      },
    };
  }
})();
