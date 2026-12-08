import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { OBJLoader } from 'three/addons/loaders/OBJLoader.js';
import { MTLLoader } from 'three/addons/loaders/MTLLoader.js';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { CameraController } from './CameraController';
import { DriftEffects } from './DriftEffects';
import { DriftPhysics } from './DriftPhysics';
import { DriftScoring } from './DriftScoring';
import { InputManager } from './InputManager';
import { buildTrackSceneObjects, DEFAULT_TRACK_CONFIG, TrackModel } from './TrackBuilder';
import { GameMode, TelemetrySnapshot, VEHICLE_PRESETS, VehiclePreset } from './types';

function createSeededRng(seed: number): () => number {
  let state = seed >>> 0;
  return () => {
    state = (state * 1664525 + 1013904223) >>> 0;
    return state / 4294967296;
  };
}

function detectSoftwareWebGL(): boolean {
  try {
    const gl = document.createElement('canvas').getContext('webgl2');
    if (!gl) return true;
    const ext = gl.getExtension('WEBGL_debug_renderer_info');
    const param = ext ? ext.UNMASKED_RENDERER_WEBGL : gl.RENDERER;
    const gpu = String(gl.getParameter(param));
    gl.getExtension('WEBGL_lose_context')?.loseContext();
    return /SwiftShader|llvmpipe|softpipe|Software|Basic Render/i.test(gpu);
  } catch {
    return true;
  }
}

function createContactShadowTexture(): THREE.CanvasTexture {
  const canvas = document.createElement('canvas');
  canvas.width = 128;
  canvas.height = 128;
  const ctx = canvas.getContext('2d')!;
  const grad = ctx.createRadialGradient(64, 64, 8, 64, 64, 60);
  grad.addColorStop(0, 'rgba(0,0,0,0.68)');
  grad.addColorStop(0.65, 'rgba(0,0,0,0.32)');
  grad.addColorStop(1, 'rgba(0,0,0,0)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 128, 128);
  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

/**
 * Multi-part procedural fallback car (used immediately before GLB finishes loading or if a GLB fails)
 */
function buildProceduralFallbackCar(accentHex: string): THREE.Group {
  const car = new THREE.Group();

  const bodyMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(accentHex),
    roughness: 0.25,
    metalness: 0.55,
  });
  const cabinMat = new THREE.MeshStandardMaterial({
    color: 0x0f172a,
    roughness: 0.15,
    metalness: 0.85,
  });
  const tireMat = new THREE.MeshStandardMaterial({
    color: 0x18181b,
    roughness: 0.85,
    metalness: 0.05,
  });
  const rimMat = new THREE.MeshStandardMaterial({
    color: 0xe2e8f0,
    roughness: 0.25,
    metalness: 0.9,
  });
  const lightMat = new THREE.MeshStandardMaterial({
    color: 0xfef08a,
    emissive: 0xfacc15,
    emissiveIntensity: 1.1,
    roughness: 0.2,
  });

  // Lower chassis
  const chassis = new THREE.Mesh(new THREE.BoxGeometry(1.85, 0.55, 4.0), bodyMat);
  chassis.position.set(0, 0.52, 0);
  chassis.castShadow = true;
  car.add(chassis);

  // Cabin canopy
  const cabin = new THREE.Mesh(new THREE.BoxGeometry(1.48, 0.48, 1.95), cabinMat);
  cabin.position.set(0, 0.96, 0.15);
  cabin.castShadow = true;
  car.add(cabin);

  // Rear spoiler
  const spoiler = new THREE.Mesh(new THREE.BoxGeometry(1.75, 0.08, 0.35), bodyMat);
  spoiler.position.set(0, 0.92, 1.82);
  spoiler.castShadow = true;
  car.add(spoiler);

  // Headlights (front is -Z)
  for (const sx of [-0.62, 0.62]) {
    const hl = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.14, 0.08), lightMat);
    hl.position.set(sx, 0.54, -2.01);
    car.add(hl);
  }

  // Four wheels
  const wheelGeo = new THREE.CylinderGeometry(0.35, 0.35, 0.26, 16);
  wheelGeo.rotateZ(Math.PI / 2);
  const rimGeo = new THREE.CylinderGeometry(0.2, 0.2, 0.28, 12);
  rimGeo.rotateZ(Math.PI / 2);

  const wheelPositions: [number, number, number][] = [
    [-0.88, 0.35, -1.28],
    [0.88, 0.35, -1.28],
    [-0.88, 0.35, 1.28],
    [0.88, 0.35, 1.28],
  ];
  for (const [wx, wy, wz] of wheelPositions) {
    const w = new THREE.Mesh(wheelGeo, tireMat);
    w.position.set(wx, wy, wz);
    w.castShadow = true;
    const r = new THREE.Mesh(rimGeo, rimMat);
    w.add(r);
    car.add(w);
  }

  return car;
}

export class WorldScene {
  private _container: HTMLElement;
  private _renderer: THREE.WebGLRenderer;
  private _scene: THREE.Scene;
  private _isSoftwareGl: boolean;
  private _clock = new THREE.Clock();
  private _frameId = 0;
  private _disposed = false;

  private _track: TrackModel;
  private _input: InputManager;
  private _scoring: DriftScoring;
  private _physics: DriftPhysics;
  private _cameraController: CameraController;
  private _effects: DriftEffects;

  private _sunLight: THREE.DirectionalLight;
  private _carRoot = new THREE.Group();
  private _carBodyTilt = new THREE.Group();
  private _carVisualSlot = new THREE.Group();
  private _glTFCarCache = new Map<string, THREE.Group>();
  private _loader = new GLTFLoader();

  private _currentPreset: VehiclePreset = VEHICLE_PRESETS[0];
  private _currentMode: GameMode = GameMode.DRIFT_SCORE;
  private _onTelemetry: (snap: TelemetrySnapshot) => void;
  private _telemetryAccum = 0;
  private _elapsedSec = 0;

  private _boundResize: () => void;

  constructor(container: HTMLElement, onTelemetry: (snap: TelemetrySnapshot) => void) {
    this._container = container;
    this._onTelemetry = onTelemetry;
    this._isSoftwareGl = detectSoftwareWebGL();

    const width = container.clientWidth || window.innerWidth;
    const height = container.clientHeight || window.innerHeight;

    // 1. Renderer with Software-WebGL guard
    this._renderer = new THREE.WebGLRenderer({
      antialias: !this._isSoftwareGl,
      powerPreference: 'high-performance',
    });
    this._renderer.outputColorSpace = THREE.SRGBColorSpace;
    this._renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this._renderer.toneMappingExposure = 1.12;
    this._renderer.setPixelRatio(this._isSoftwareGl ? 1 : Math.min(window.devicePixelRatio, 2));
    this._renderer.setSize(width, height);
    this._renderer.shadowMap.enabled = !this._isSoftwareGl;
    this._renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    container.appendChild(this._renderer.domElement);

    // 2. Scene, Sky & Fog (matching Godot Main.tscn Environment)
    this._scene = new THREE.Scene();
    const skyColor = new THREE.Color(0x526175);
    this._scene.background = skyColor;
    this._scene.fog = new THREE.Fog(0x526175, 130, 520);

    // Procedural Studio PMREM Environment Map
    const pmremGenerator = new THREE.PMREMGenerator(this._renderer);
    this._scene.environment = pmremGenerator.fromScene(new RoomEnvironment(), 0.04).texture;
    pmremGenerator.dispose();

    // 3. Three-point / Outdoor Daylight Rig
    const hemiLight = new THREE.HemisphereLight(0xcbd5e1, 0x334155, 0.85);
    this._scene.add(hemiLight);

    this._sunLight = new THREE.DirectionalLight(0xfff4e0, 1.85);
    this._sunLight.position.set(35, 55, 25);
    this._sunLight.castShadow = !this._isSoftwareGl;
    this._sunLight.shadow.mapSize.width = 1024;
    this._sunLight.shadow.mapSize.height = 1024;
    this._sunLight.shadow.camera.near = 5;
    this._sunLight.shadow.camera.far = 160;
    const d = 42;
    this._sunLight.shadow.camera.left = -d;
    this._sunLight.shadow.camera.right = d;
    this._sunLight.shadow.camera.top = d;
    this._sunLight.shadow.camera.bottom = -d;
    this._sunLight.shadow.bias = -0.0005;
    this._sunLight.shadow.normalBias = 0.02;
    this._scene.add(this._sunLight);
    this._scene.add(this._sunLight.target);

    // 4. Core Game Systems
    this._track = new TrackModel(DEFAULT_TRACK_CONFIG);
    this._scoring = new DriftScoring();
    this._input = new InputManager(() => this.restart());
    this._physics = new DriftPhysics(this._currentPreset.handling, this._track);
    this._cameraController = new CameraController(width / height);
    this._effects = new DriftEffects();

    // 5. Build Track & Environment Props
    const maxAniso = this._renderer.capabilities.getMaxAnisotropy();
    const trackGroup = buildTrackSceneObjects(this._track, maxAniso);
    this._scene.add(trackGroup);
    this._scene.add(this._effects.group);
    this.populateEnvironmentProps();

    // 6. Setup Player Car Rig + Contact Shadow
    this._carRoot.add(this._carBodyTilt);
    this._carBodyTilt.add(this._carVisualSlot);
    const contactShadow = new THREE.Mesh(
      new THREE.PlaneGeometry(3.4, 5.2),
      new THREE.MeshBasicMaterial({
        map: createContactShadowTexture(),
        transparent: true,
        depthWrite: false,
        opacity: 0.72,
      })
    );
    contactShadow.rotation.x = -Math.PI / 2;
    contactShadow.position.y = 0.012;
    this._carRoot.add(contactShadow);
    this._scene.add(this._carRoot);

    this.loadVehiclePreset(this._currentPreset);
    this._carRoot.position.copy(this._physics.position);
    this._carRoot.rotation.y = this._physics.yaw;
    this._cameraController.snapTo(this._physics.position, this._physics.yaw);

    if (!this._isSoftwareGl) {
      this._renderer.compile(this._scene, this._cameraController.camera);
    }

    this._boundResize = this.handleResize.bind(this);
    window.addEventListener('resize', this._boundResize);

    // Start loop
    this._clock.start();
    this.scheduleNextTick();
  }

  private loadGltfCached(url: string, onLoad: (scene: THREE.Group) => void): void {
    this._loader.load(
      url,
      (gltf) => {
        if (this._disposed) return;
        const base = gltf.scene;
        base.traverse((child) => {
          if ((child as THREE.Mesh).isMesh) {
            child.castShadow = !this._isSoftwareGl;
            child.receiveShadow = true;
          }
        });
        onLoad(base);
      },
      undefined,
      () => {
        // Ignore missing optional prop
      }
    );
  }

  private loadObjProp(name: string, onLoad: (obj: THREE.Group) => void): void {
    const mtlLoader = new MTLLoader();
    mtlLoader.setPath('/models/trackprops/');
    mtlLoader.load(
      `${name}.mtl`,
      (materials) => {
        if (this._disposed) return;
        materials.preload();
        const objLoader = new OBJLoader();
        objLoader.setMaterials(materials);
        objLoader.setPath('/models/trackprops/');
        objLoader.load(
          `${name}.obj`,
          (obj) => {
            if (this._disposed) return;
            obj.traverse((child) => {
              if ((child as THREE.Mesh).isMesh) {
                child.castShadow = !this._isSoftwareGl;
                child.receiveShadow = true;
              }
            });
            onLoad(obj);
          },
          undefined,
          () => {
            // Ignore missing optional prop
          }
        );
      },
      undefined,
      () => {
        // Fallback without MTL
      }
    );
  }

  private populateEnvironmentProps(): void {
    const { trackWidth } = this._track.config;
    const halfW = trackWidth * 0.5;
    const finishZ = -170.0;
    const minPropClearance = halfW + 11.5;

    // 1. Start/Finish Checkered Banner & Sector Racing Arch (Modular Track Pack)
    this.loadObjProp('Prop_Track_Banner_Finish_Line_Double_Checkered', (banner) => {
      banner.scale.set(4.2, 4.2, 6.2);
      banner.position.set(0, 0, finishZ - 3.1);
      this._scene.add(banner);
    });

    this.loadObjProp('Prop_Track_Arch_1x4', (arch) => {
      arch.scale.set(4.2, 4.2, 5.8);
      arch.position.set(52, 0, finishZ - 2.9);
      this._scene.add(arch);
    });

    this.loadGltfCached('/models/environment/trafficlight_A.gltf', (base) => {
      for (const side of [-1, 1]) {
        const tl = base.clone();
        tl.position.set(4.0, 0, finishZ + side * (halfW + 1.6));
        tl.rotation.y = -Math.PI / 2;
        tl.scale.setScalar(7.5);
        this._scene.add(tl);
      }
    });

    // Spectator Fence Railings & Posts along Main Straight
    this.loadObjProp('Prop_Decorative_Fence_Railing', (baseRail) => {
      for (let x = -55; x <= 55; x += 9) {
        const rail = baseRail.clone();
        rail.position.set(x, -0.5, finishZ - halfW - 2.2);
        rail.scale.set(4.5, 1.6, 2.0);
        this._scene.add(rail);
      }
    });
    this.loadObjProp('Prop_Decorative_Fence_Post', (basePost) => {
      for (let x = -55; x <= 55; x += 9) {
        const post = basePost.clone();
        post.position.set(x, 0, finishZ - halfW - 2.2);
        post.scale.set(2.0, 1.8, 2.0);
        this._scene.add(post);
      }
    });

    // 2. Corner Warning & Chevron Signs (Modular Track Pack)
    const n = this._track.centerline.length;
    const warningGroups = new Map<string, number[]>([
      ['Prop_Track_Sign_Upcoming_Curve_90', [34, 198]],
      ['Prop_Track_Sign_Upcoming_Esse', [66, 168]],
      ['Prop_Track_Sign_Upcoming_Curve_180', [114]],
    ]);
    warningGroups.forEach((indices, propName) => {
      this.loadObjProp(propName, (base) => {
        for (const rawIdx of indices) {
          const idx = rawIdx % n;
          const p = this._track.centerline[idx];
          const tan = this._track.tangents[idx];
          const nrm = this._track.normals[idx];
          const sign = base.clone();
          sign.position.set(p.x + nrm.x * (halfW + 2.0), 0, p.z + nrm.z * (halfW + 2.0));
          sign.rotation.y = Math.atan2(-tan.x, -tan.z) - Math.PI / 2;
          sign.scale.setScalar(3.4);
          this._scene.add(sign);
        }
      });
    });

    this.loadObjProp('Prop_Track_Sign_On_Curve', (base) => {
      const chevronIndices = [46, 52, 82, 98, 126, 134, 152, 184, 210];
      for (const rawIdx of chevronIndices) {
        const idx = rawIdx % n;
        const p = this._track.centerline[idx];
        const nrm = this._track.normals[idx];
        const chev = base.clone();
        chev.position.set(p.x + nrm.x * (halfW + 2.2), 0.2, p.z + nrm.z * (halfW + 2.2));
        chev.rotation.y = Math.atan2(-nrm.x, -nrm.z);
        chev.scale.setScalar(2.5);
        this._scene.add(chev);
      }
    });

    // 3. KayKit City Builder Bits — Diverse Buildings (building_A..H) + Watertower
    const buildingUrls = [
      '/models/environment/building_A.gltf',
      '/models/environment/building_B.gltf',
      '/models/environment/building_C.gltf',
      '/models/environment/building_D.gltf',
      '/models/environment/building_E.gltf',
      '/models/environment/building_F.gltf',
      '/models/environment/building_G.gltf',
      '/models/environment/building_H.gltf',
    ];
    const buildingSpots: [number, number, number, number, number][] = [
      [-85, -212, 0, 8.5, 0],
      [-38, -214, 0, 9.5, 2],
      [15, -212, 0, 8.0, 4],
      [65, -214, 0, 9.2, 6],
      [120, -205, -0.4, 8.5, 1],
      [206, -140, -Math.PI / 2, 9.0, 3],
      [212, -65, -Math.PI / 2, 8.2, 5],
      [198, 35, -Math.PI / 2, 9.5, 7],
      [192, 120, -Math.PI / 2, 8.0, 2],
      [90, 218, Math.PI, 8.8, 0],
      [20, 224, Math.PI, 9.6, 6],
      [-55, 216, Math.PI, 8.4, 4],
      [-125, 198, Math.PI * 0.85, 8.6, 1],
      [-202, 105, Math.PI / 2, 8.8, 7],
      [-196, 10, Math.PI / 2, 8.2, 3],
      [-206, -90, Math.PI / 2, 9.2, 5],
      [-185, -182, 0.5, 8.0, 0],
      [-22, -95, Math.PI, 7.5, 2],
      [22, -95, Math.PI, 8.2, 6],
      [-35, 5, Math.PI / 2, 7.8, 4],
      [35, 5, -Math.PI / 2, 8.4, 7],
      [-20, 92, 0, 7.6, 1],
      [24, 92, 0, 8.0, 3],
    ];
    buildingUrls.forEach((url, typeIdx) => {
      const matching = buildingSpots.filter((s) => s[4] % buildingUrls.length === typeIdx);
      if (matching.length === 0) return;
      this.loadGltfCached(url, (base) => {
        for (const [bx, bz, rotY, scl] of matching) {
          if (!this._track.isClearOfTrack(bx, bz, minPropClearance)) continue;
          const b = base.clone();
          b.position.set(bx, 0, bz);
          b.rotation.y = rotY;
          b.scale.setScalar(scl);
          this._scene.add(b);
        }
      });
    });

    this.loadGltfCached('/models/environment/watertower.gltf', (wt) => {
      if (this._track.isClearOfTrack(0, 42, minPropClearance)) {
        wt.position.set(0, 0, 42);
        wt.scale.setScalar(14.0);
        this._scene.add(wt);
      }
    });

    this.loadObjProp('Prop_Decorative_Lighthouse', (lh) => {
      if (this._track.isClearOfTrack(0, -45, minPropClearance)) {
        lh.position.set(0, 0, -45);
        lh.scale.setScalar(3.4);
        this._scene.add(lh);
      }
    });

    // 4. Streetlights & Paddock Props (KayKit)
    this.loadGltfCached('/models/environment/streetlight.gltf', (base) => {
      const step = Math.max(1, Math.floor(n / 28));
      for (let i = 0; i < n; i += step) {
        const p = this._track.centerline[i];
        const nrm = this._track.normals[i];
        const lightPost = base.clone();
        lightPost.position.set(p.x + nrm.x * (halfW + 1.8), 0, p.z + nrm.z * (halfW + 1.8));
        lightPost.rotation.y = Math.atan2(-nrm.x, -nrm.z) - Math.PI / 2;
        lightPost.scale.setScalar(5.8);
        this._scene.add(lightPost);
      }
    });

    this.loadGltfCached('/models/environment/bench.gltf', (base) => {
      for (const bx of [-36, -18, 18, 36]) {
        const b = base.clone();
        b.position.set(bx, 0, -183.5);
        b.scale.setScalar(6.0);
        this._scene.add(b);
      }
    });
    this.loadGltfCached('/models/environment/firehydrant.gltf', (base) => {
      for (const fx of [-12, 12]) {
        const f = base.clone();
        f.position.set(fx, 0, -182.5);
        f.scale.setScalar(6.0);
        this._scene.add(f);
      }
    });
    this.loadGltfCached('/models/environment/dumpster.gltf', (base) => {
      for (const [dx, rot] of [[-48, 0.2], [48, -0.2]] as [number, number][]) {
        const d = base.clone();
        d.position.set(dx, 0, -185.0);
        d.rotation.y = rot;
        d.scale.setScalar(6.0);
        this._scene.add(d);
      }
    });

    // 5. Trees, Bushes & Rocks (Modular Track Pack + KayKit)
    const rng = createSeededRng(2026);
    const treeNames = [
      'Prop_Decorative_Tree_Cedar_1',
      'Prop_Decorative_Tree_Elm_1',
      'Prop_Decorative_Tree_Elm_2',
    ];
    const treePlacements: { type: number; x: number; z: number; rot: number; scl: number }[] = [];
    for (let i = 0; i < 72; i++) {
      const tx = -225 + rng() * 450;
      const tz = -230 + rng() * 465;
      if (!this._track.isClearOfTrack(tx, tz, halfW + 7.0)) continue;
      if (Math.abs(tx) < 55 && Math.abs(tz) < 110) continue;
      treePlacements.push({
        type: Math.floor(rng() * treeNames.length),
        x: tx,
        z: tz,
        rot: rng() * Math.PI * 2,
        scl: 3.0 + rng() * 1.4,
      });
    }
    treeNames.forEach((tName, tIdx) => {
      const subset = treePlacements.filter((tp) => tp.type === tIdx);
      if (subset.length === 0) return;
      this.loadObjProp(tName, (base) => {
        for (const tp of subset) {
          const tree = base.clone();
          tree.position.set(tp.x, 0, tp.z);
          tree.rotation.y = tp.rot;
          tree.scale.setScalar(tp.scl);
          this._scene.add(tree);
        }
      });
    });

    const bushPlacements: { x: number; z: number; rot: number; scl: number }[] = [];
    for (let i = 0; i < 36; i++) {
      const bx = -200 + rng() * 400;
      const bz = -210 + rng() * 420;
      if (!this._track.isClearOfTrack(bx, bz, halfW + 4.5)) continue;
      bushPlacements.push({
        x: bx,
        z: bz,
        rot: rng() * Math.PI * 2,
        scl: 6.0 + rng() * 3.0,
      });
    }
    this.loadGltfCached('/models/environment/bush.gltf', (base) => {
      for (const bp of bushPlacements) {
        const bush = base.clone();
        bush.position.set(bp.x, 0, bp.z);
        bush.rotation.y = bp.rot;
        bush.scale.setScalar(bp.scl);
        this._scene.add(bush);
      }
    });

    const rockNames = ['Prop_Decorative_Rock_1', 'Prop_Decorative_Rock_2'];
    const rockPlacements: { type: number; x: number; z: number; rot: number; scl: number }[] = [];
    for (let i = 0; i < 28; i++) {
      const rx = -210 + rng() * 420;
      const rz = -210 + rng() * 420;
      if (!this._track.isClearOfTrack(rx, rz, halfW + 5.5)) continue;
      rockPlacements.push({
        type: Math.floor(rng() * rockNames.length),
        x: rx,
        z: rz,
        rot: rng() * Math.PI * 2,
        scl: 2.8 + rng() * 2.0,
      });
    }
    rockNames.forEach((rName, rIdx) => {
      const subset = rockPlacements.filter((rp) => rp.type === rIdx);
      if (subset.length === 0) return;
      this.loadObjProp(rName, (base) => {
        for (const rp of subset) {
          const rock = base.clone();
          rock.position.set(rp.x, 0, rp.z);
          rock.rotation.y = rp.rot;
          rock.scale.setScalar(rp.scl);
          this._scene.add(rock);
        }
      });
    });
  }

  public setVehiclePreset(presetId: string): void {
    const found = VEHICLE_PRESETS.find((p) => p.id === presetId);
    if (!found || found.id === this._currentPreset.id) return;
    this._currentPreset = found;
    this._physics.setHandling(found.handling);
    this.loadVehiclePreset(found);
    this.restart();
  }

  public setGameMode(mode: GameMode): void {
    this._currentMode = mode;
    this.restart();
  }

  public setAutoThrottle(enabled: boolean): void {
    this._input.setAutoThrottle(enabled);
  }

  public setMuted(muted: boolean): void {
    this._effects.setMuted(muted);
  }

  public getInputManager(): InputManager {
    return this._input;
  }

  public restart(): void {
    this._scoring.resetAll();
    this._physics.reset(this._track);
    this._effects.clearMarks();
    this._carRoot.position.copy(this._physics.position);
    this._carRoot.rotation.y = this._physics.yaw;
    this._carBodyTilt.rotation.set(0, 0, 0);
    this._cameraController.snapTo(this._physics.position, this._physics.yaw);
  }

  private loadVehiclePreset(preset: VehiclePreset): void {
    const clearSlot = () => {
      while (this._carVisualSlot.children.length > 0) {
        this._carVisualSlot.remove(this._carVisualSlot.children[0]);
      }
    };

    const cached = this._glTFCarCache.get(preset.id);
    if (cached) {
      clearSlot();
      this._carVisualSlot.add(cached);
      return;
    }

    // Immediate procedural placeholder while GLB loads
    clearSlot();
    this._carVisualSlot.add(buildProceduralFallbackCar(preset.accentColor));

    this._loader.load(
      preset.modelUrl,
      (gltf) => {
        if (this._disposed) return;
        const model = gltf.scene;
        model.traverse((child) => {
          if ((child as THREE.Mesh).isMesh) {
            child.castShadow = true;
            child.receiveShadow = true;
          }
        });

        // Match DriftController.gd: GLB front axle is +Z, game forward is -Z
        model.rotation.y = Math.PI;
        model.updateMatrixWorld(true);

        const box = new THREE.Box3().setFromObject(model);
        const size = new THREE.Vector3();
        box.getSize(size);
        const maxDim = Math.max(size.x, size.y, size.z);
        if (maxDim > 0.01 && (maxDim < 2.5 || maxDim > 5.5)) {
          const normScale = 4.0 / maxDim;
          model.scale.multiplyScalar(normScale);
          model.updateMatrixWorld(true);
        }

        // Ground tires flush at y = 0 and center X/Z
        const groundedBox = new THREE.Box3().setFromObject(model);
        const center = new THREE.Vector3();
        groundedBox.getCenter(center);
        model.position.x -= center.x;
        model.position.z -= center.z;
        model.position.y -= groundedBox.min.y;

        this._glTFCarCache.set(preset.id, model);
        if (this._currentPreset.id === preset.id) {
          clearSlot();
          this._carVisualSlot.add(model);
        }
      },
      undefined,
      () => {
        // Keep procedural fallback car on error
      }
    );
  }

  private handleResize(): void {
    if (this._disposed) return;
    const width = this._container.clientWidth || window.innerWidth;
    const height = this._container.clientHeight || window.innerHeight;
    this._cameraController.resize(width / height);
    this._renderer.setSize(width, height);
    this._renderer.setPixelRatio(this._isSoftwareGl ? 1 : Math.min(window.devicePixelRatio, 2));
  }

  private afterDraw(cb: () => void): void {
    const gl = this._renderer.getContext() as WebGL2RenderingContext;
    if (typeof gl.fenceSync === 'function') {
      const sync = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0);
      gl.flush();
      const poll = () => {
        if (this._disposed) return;
        const state = sync && gl.getSyncParameter(sync, gl.SYNC_STATUS);
        if (state === gl.UNSIGNALED) {
          this._frameId = window.setTimeout(poll, 5);
        } else {
          if (sync) gl.deleteSync(sync);
          this._frameId = window.setTimeout(cb, 80);
        }
      };
      this._frameId = window.setTimeout(poll, 5);
    } else {
      this._frameId = window.setTimeout(cb, 80);
    }
  }

  private scheduleNextTick(): void {
    if (this._disposed) return;
    if (this._isSoftwareGl) {
      this.afterDraw(() => this.tick());
    } else {
      this._frameId = requestAnimationFrame(() => this.tick());
    }
  }

  private tick(): void {
    if (this._disposed) return;

    const delta = this._clock.getDelta();
    this._elapsedSec += delta;

    const inputState = this._input.getState();
    const { telemetry, crashIntensity } = this._physics.step(
      delta,
      this._elapsedSec,
      inputState,
      this._track,
      this._scoring
    );

    if (crashIntensity > 0) {
      this._cameraController.addShake(crashIntensity, 14.0);
    }

    // Update car transforms
    this._carRoot.position.copy(this._physics.position);
    this._carRoot.rotation.y = this._physics.yaw;
    this._carBodyTilt.rotation.z = telemetry.bodyRoll;
    this._carBodyTilt.rotation.x = telemetry.bodyPitch;

    // Keep directional sun shadow frustum centered on player car
    this._sunLight.position.set(
      this._physics.position.x + 35,
      55,
      this._physics.position.z + 25
    );
    this._sunLight.target.position.copy(this._physics.position);
    this._sunLight.target.updateMatrixWorld();

    // Update camera
    this._cameraController.update(
      delta,
      this._physics.position,
      this._physics.yaw,
      this._physics.velocity,
      telemetry.speedMs
    );

    // Update skidmarks, tire smoke & audio
    this._effects.update(
      delta,
      telemetry.isDrifting,
      telemetry.slipAngle,
      telemetry.speedMs,
      telemetry.rearLeftPos,
      telemetry.rearRightPos
    );

    // Render
    this._renderer.render(this._scene, this._cameraController.camera);

    // Throttled React HUD snapshot (~24Hz so React doesn't re-render needlessly)
    this._telemetryAccum += delta;
    if (this._telemetryAccum >= 0.04) {
      this._telemetryAccum = 0;
      this._onTelemetry({
        speedMs: telemetry.speedMs,
        speedKmh: Math.round(telemetry.speedMs * 3.6),
        slipAngle: telemetry.slipAngle,
        signedSlipAngle: telemetry.signedSlipAngle,
        steerAngle: telemetry.steerAngle,
        steerInput: telemetry.steerInput,
        handbrakeActive: telemetry.handbrakeActive,
        autoThrottle: this._input.getAutoThrottle(),
        driftState: this._scoring.getState(),
        score: this._scoring.getScore(),
        pendingScore: this._scoring.getPendingScore(),
        bestScore: this._scoring.getBestScore(),
        combo: this._scoring.getCombo(),
        comboMultiplier: this._scoring.getComboMultiplier(),
        lapCount: telemetry.lapCount,
        lapTime: telemetry.lapTime,
        bestLapTime: telemetry.bestLapTime,
        lastLapTime: telemetry.lastLapTime,
        mode: this._currentMode,
        vehicleId: this._currentPreset.id,
        crashedRecently: telemetry.crashedRecently,
      });
    }

    this.scheduleNextTick();
  }

  public dispose(): void {
    this._disposed = true;
    cancelAnimationFrame(this._frameId);
    clearTimeout(this._frameId);
    window.removeEventListener('resize', this._boundResize);
    this._input.dispose();
    this._effects.dispose();
    this._renderer.dispose();
    if (this._renderer.domElement.parentNode === this._container) {
      this._container.removeChild(this._renderer.domElement);
    }
  }
}
