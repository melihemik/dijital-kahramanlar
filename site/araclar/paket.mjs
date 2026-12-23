// three.js'in yalnızca kullanılan parçalarını tek dosyada toplar: ../uc-boyut/three.js
import { build } from "esbuild";
import { fileURLToPath } from "node:url";

const HERE = fileURLToPath(new URL(".", import.meta.url));
await build({
  stdin: {
    resolveDir: HERE,
    contents: `
      export { AmbientLight, CanvasTexture, CircleGeometry, Color, DirectionalLight, DynamicDrawUsage, Group, HemisphereLight, InstancedMesh, Mesh,
        MeshBasicMaterial, MeshStandardMaterial, Object3D, OrthographicCamera, PMREMGenerator, Scene, ShaderMaterial, SphereGeometry, BackSide, Vector2, WebGLRenderer } from "three";
      export { GLTFLoader } from "three/examples/jsm/loaders/GLTFLoader.js";
      export { MeshoptDecoder } from "three/examples/jsm/libs/meshopt_decoder.module.js";
    `,
  },
  bundle: true, minify: true, format: "iife", globalName: "THREE", target: "es2020",
  legalComments: "inline", outfile: HERE + "../uc-boyut/three.js",
});
