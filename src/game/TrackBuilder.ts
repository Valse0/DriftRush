import * as THREE from 'three';

export interface TrackConfig {
  trackWidth: number;
}

export const DEFAULT_TRACK_CONFIG: TrackConfig = {
  trackWidth: 18.0,
};

const SUBDIVISIONS_PER_SEGMENT = 16;

// Must stay 1:1 with GodotProject/Scripts/TestTrack.gd CONTROL_POINTS
const CONTROL_POINTS: [number, number][] = [
  [-75.0, -170.0],
  [0.0, -170.0],
  [75.0, -170.0],
  [148.0, -142.0],
  [168.0, -72.0],
  [112.0, -6.0],
  [155.0, 72.0],
  [128.0, 152.0],
  [25.0, 182.0],
  [-90.0, 158.0],
  [-155.0, 82.0],
  [-120.0, -6.0],
  [-162.0, -92.0],
  [-135.0, -152.0],
];

function catmullRom(
  p0: [number, number],
  p1: [number, number],
  p2: [number, number],
  p3: [number, number],
  t: number
): THREE.Vector3 {
  const t2 = t * t;
  const t3 = t2 * t;
  const x =
    0.5 *
    (2 * p1[0] +
      (-p0[0] + p2[0]) * t +
      (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 +
      (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3);
  const z =
    0.5 *
    (2 * p1[1] +
      (-p0[1] + p2[1]) * t +
      (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 +
      (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3);
  return new THREE.Vector3(x, 0, z);
}

export interface ClosestTrackPoint {
  point: THREE.Vector3;
  tangent: THREE.Vector3;
  normal: THREE.Vector3;
  signedOffset: number;
  progress: number;
}

export class TrackModel {
  public readonly config: TrackConfig;
  public readonly centerline: THREE.Vector3[] = [];
  public readonly tangents: THREE.Vector3[] = [];
  public readonly normals: THREE.Vector3[] = [];
  public readonly cumulativeLengths: number[] = [];
  public readonly totalLength: number;

  constructor(config: TrackConfig = DEFAULT_TRACK_CONFIG) {
    this.config = config;
    const ctrlCount = CONTROL_POINTS.length;

    for (let i = 0; i < ctrlCount; i++) {
      const p0 = CONTROL_POINTS[(i - 1 + ctrlCount) % ctrlCount];
      const p1 = CONTROL_POINTS[i];
      const p2 = CONTROL_POINTS[(i + 1) % ctrlCount];
      const p3 = CONTROL_POINTS[(i + 2) % ctrlCount];
      for (let s = 0; s < SUBDIVISIONS_PER_SEGMENT; s++) {
        this.centerline.push(catmullRom(p0, p1, p2, p3, s / SUBDIVISIONS_PER_SEGMENT));
      }
    }

    const n = this.centerline.length;
    let total = 0;
    for (let i = 0; i < n; i++) {
      const prev = this.centerline[(i - 1 + n) % n];
      const curr = this.centerline[i];
      const next = this.centerline[(i + 1) % n];
      const tan = next.clone().sub(prev).normalize();
      const outward = new THREE.Vector3(tan.z, 0, -tan.x).normalize();
      this.tangents.push(tan);
      this.normals.push(outward);
      this.cumulativeLengths.push(total);
      total += curr.distanceTo(next);
    }
    this.totalLength = total;
  }

  public isClearOfTrack(x: number, z: number, minClearance: number): boolean {
    const minSq = minClearance * minClearance;
    for (let i = 0; i < this.centerline.length; i += 2) {
      const p = this.centerline[i];
      const dx = x - p.x;
      const dz = z - p.z;
      if (dx * dx + dz * dz < minSq) return false;
    }
    return true;
  }

  public getClosestPoint(pos: THREE.Vector3): ClosestTrackPoint {
    const n = this.centerline.length;
    let bestDistSq = Infinity;
    let bestIdx = 0;
    let bestT = 0;
    const bestPoint = new THREE.Vector3();

    for (let i = 0; i < n; i++) {
      const a = this.centerline[i];
      const b = this.centerline[(i + 1) % n];
      const abx = b.x - a.x;
      const abz = b.z - a.z;
      const abLenSq = abx * abx + abz * abz;
      let t = 0;
      if (abLenSq > 1e-6) {
        t = ((pos.x - a.x) * abx + (pos.z - a.z) * abz) / abLenSq;
        t = Math.max(0, Math.min(1, t));
      }
      const px = a.x + abx * t;
      const pz = a.z + abz * t;
      const dx = pos.x - px;
      const dz = pos.z - pz;
      const dSq = dx * dx + dz * dz;
      if (dSq < bestDistSq) {
        bestDistSq = dSq;
        bestIdx = i;
        bestT = t;
        bestPoint.set(px, 0, pz);
      }
    }

    const nextIdx = (bestIdx + 1) % n;
    const tangent = this.tangents[bestIdx].clone().lerp(this.tangents[nextIdx], bestT).normalize();
    const normal = new THREE.Vector3(tangent.z, 0, -tangent.x).normalize();
    const toPos = pos.clone().sub(bestPoint);
    toPos.y = 0;
    const signedOffset = toPos.dot(normal);

    const segLen = this.centerline[bestIdx].distanceTo(this.centerline[nextIdx]);
    const progress = (this.cumulativeLengths[bestIdx] + segLen * bestT) / this.totalLength;

    return {
      point: bestPoint,
      tangent,
      normal,
      signedOffset,
      progress,
    };
  }

  public getSpawnTransform(): { position: THREE.Vector3; yaw: number } {
    return {
      position: new THREE.Vector3(0, 0, -170),
      yaw: -Math.PI / 2,
    };
  }
}

function createAsphaltTexture(maxAniso: number): THREE.CanvasTexture {
  const canvas = document.createElement('canvas');
  canvas.width = 512;
  canvas.height = 512;
  const ctx = canvas.getContext('2d')!;

  ctx.fillStyle = '#24272c';
  ctx.fillRect(0, 0, 512, 512);

  for (let i = 0; i < 6500; i++) {
    const x = Math.random() * 512;
    const y = Math.random() * 512;
    const v = 30 + Math.floor(Math.random() * 24);
    ctx.fillStyle = `rgb(${v}, ${v + 2}, ${v + 5})`;
    ctx.fillRect(x, y, 2, 2);
  }

  const curbWidth = 28;
  const stripes = 8;
  const stripeH = 512 / stripes;
  for (let i = 0; i < stripes; i++) {
    ctx.fillStyle = i % 2 === 0 ? '#dc2626' : '#f1f5f9';
    ctx.fillRect(0, i * stripeH, curbWidth, stripeH);
    ctx.fillRect(512 - curbWidth, i * stripeH, curbWidth, stripeH);
  }

  ctx.fillStyle = 'rgba(248, 250, 252, 0.85)';
  ctx.fillRect(curbWidth + 6, 0, 6, 512);
  ctx.fillRect(512 - curbWidth - 12, 0, 6, 512);

  ctx.fillStyle = 'rgba(250, 204, 21, 0.72)';
  for (let i = 0; i < 4; i++) {
    ctx.fillRect(253, i * 128 + 20, 6, 72);
  }

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.anisotropy = maxAniso;
  return tex;
}

function createCheckerTexture(maxAniso: number): THREE.CanvasTexture {
  const canvas = document.createElement('canvas');
  canvas.width = 256;
  canvas.height = 64;
  const ctx = canvas.getContext('2d')!;
  const cols = 16;
  const rows = 4;
  const cw = canvas.width / cols;
  const ch = canvas.height / rows;
  for (let r = 0; r < rows; r++) {
    for (let c = 0; c < cols; c++) {
      ctx.fillStyle = (r + c) % 2 === 0 ? '#f8fafc' : '#0f172a';
      ctx.fillRect(c * cw, r * ch, cw, ch);
    }
  }
  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = maxAniso;
  return tex;
}

function createGroundTexture(maxAniso: number): THREE.CanvasTexture {
  const canvas = document.createElement('canvas');
  canvas.width = 256;
  canvas.height = 256;
  const ctx = canvas.getContext('2d')!;
  ctx.fillStyle = '#29382e';
  ctx.fillRect(0, 0, 256, 256);

  ctx.strokeStyle = 'rgba(255,255,255,0.035)';
  ctx.lineWidth = 1;
  for (let i = 0; i <= 256; i += 32) {
    ctx.beginPath();
    ctx.moveTo(i, 0);
    ctx.lineTo(i, 256);
    ctx.stroke();
    ctx.beginPath();
    ctx.moveTo(0, i);
    ctx.lineTo(256, i);
    ctx.stroke();
  }

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(60, 60);
  tex.anisotropy = maxAniso;
  return tex;
}

function buildRibbonGeometry(
  points: THREE.Vector3[],
  normals: THREE.Vector3[],
  offsetMin: number,
  offsetMax: number,
  y: number,
  uvLengthScale: number
): THREE.BufferGeometry {
  const n = points.length;
  const positions: number[] = [];
  const uvs: number[] = [];
  const normArr: number[] = [];
  const indices: number[] = [];

  for (let i = 0; i <= n; i++) {
    const idx = i % n;
    const p = points[idx];
    const norm = normals[idx];
    const v = (i / n) * uvLengthScale;

    positions.push(p.x + norm.x * offsetMin, y, p.z + norm.z * offsetMin);
    uvs.push(0, v);
    normArr.push(0, 1, 0);

    positions.push(p.x + norm.x * offsetMax, y, p.z + norm.z * offsetMax);
    uvs.push(1, v);
    normArr.push(0, 1, 0);
  }

  for (let i = 0; i < n; i++) {
    const a = i * 2;
    const b = a + 1;
    const c = a + 2;
    const d = a + 3;
    indices.push(a, c, b);
    indices.push(b, c, d);
  }

  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
  geo.setAttribute('uv', new THREE.Float32BufferAttribute(uvs, 2));
  geo.setAttribute('normal', new THREE.Float32BufferAttribute(normArr, 3));
  geo.setIndex(indices);
  return geo;
}

function buildBarrierMesh(
  points: THREE.Vector3[],
  normals: THREE.Vector3[],
  offset: number,
  height: number,
  thickness: number
): THREE.Mesh {
  const n = points.length;
  const positions: number[] = [];
  const normArr: number[] = [];
  const indices: number[] = [];

  const innerOff = offset - thickness * 0.5;
  const outerOff = offset + thickness * 0.5;

  for (let i = 0; i < n; i++) {
    const nextIdx = (i + 1) % n;
    const p0 = points[i];
    const n0 = normals[i];
    const p1 = points[nextIdx];
    const n1 = normals[nextIdx];

    const i0b = new THREE.Vector3(p0.x + n0.x * innerOff, 0, p0.z + n0.z * innerOff);
    const i0t = new THREE.Vector3(i0b.x, height, i0b.z);
    const o0b = new THREE.Vector3(p0.x + n0.x * outerOff, 0, p0.z + n0.z * outerOff);
    const o0t = new THREE.Vector3(o0b.x, height, o0b.z);

    const i1b = new THREE.Vector3(p1.x + n1.x * innerOff, 0, p1.z + n1.z * innerOff);
    const i1t = new THREE.Vector3(i1b.x, height, i1b.z);
    const o1b = new THREE.Vector3(p1.x + n1.x * outerOff, 0, p1.z + n1.z * outerOff);
    const o1t = new THREE.Vector3(o1b.x, height, o1b.z);

    const addQuad = (
      a: THREE.Vector3,
      b: THREE.Vector3,
      c: THREE.Vector3,
      d: THREE.Vector3,
      faceNorm: THREE.Vector3
    ) => {
      const base = positions.length / 3;
      positions.push(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, d.x, d.y, d.z);
      for (let k = 0; k < 4; k++) {
        normArr.push(faceNorm.x, faceNorm.y, faceNorm.z);
      }
      indices.push(base, base + 1, base + 2, base, base + 2, base + 3);
    };

    addQuad(i0t, o0t, o1t, i1t, new THREE.Vector3(0, 1, 0));
    addQuad(i0b, i0t, i1t, i1b, n0.clone().negate());
    addQuad(o1b, o1t, o0t, o0b, n0.clone());
  }

  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
  geo.setAttribute('normal', new THREE.Float32BufferAttribute(normArr, 3));
  geo.setIndex(indices);

  const mat = new THREE.MeshStandardMaterial({
    color: 0xdbeafe,
    roughness: 0.45,
    metalness: 0.35,
  });

  const mesh = new THREE.Mesh(geo, mat);
  mesh.castShadow = true;
  mesh.receiveShadow = true;
  return mesh;
}

export function buildTrackSceneObjects(
  track: TrackModel,
  maxAniso: number
): THREE.Group {
  const group = new THREE.Group();
  const { trackWidth } = track.config;
  const halfWidth = trackWidth * 0.5;

  // 1. Ground terrain plane
  const groundTex = createGroundTexture(maxAniso);
  const groundGeo = new THREE.PlaneGeometry(1800, 1800);
  groundGeo.rotateX(-Math.PI / 2);
  const groundMat = new THREE.MeshStandardMaterial({
    map: groundTex,
    roughness: 0.95,
    metalness: 0.0,
  });
  const groundMesh = new THREE.Mesh(groundGeo, groundMat);
  groundMesh.position.y = -0.04;
  groundMesh.receiveShadow = true;
  group.add(groundMesh);

  // 2. Track asphalt surface ribbon
  const asphaltTex = createAsphaltTexture(maxAniso);
  const trackGeo = buildRibbonGeometry(
    track.centerline,
    track.normals,
    -halfWidth,
    halfWidth,
    0.0,
    115
  );
  const trackMat = new THREE.MeshStandardMaterial({
    map: asphaltTex,
    roughness: 0.88,
    metalness: 0.05,
    side: THREE.DoubleSide,
  });
  const trackMesh = new THREE.Mesh(trackGeo, trackMat);
  trackMesh.receiveShadow = true;
  group.add(trackMesh);

  // 3. Inner and outer guardrails
  const innerBarrier = buildBarrierMesh(
    track.centerline,
    track.normals,
    -halfWidth - 0.55,
    1.05,
    0.85
  );
  const outerBarrier = buildBarrierMesh(
    track.centerline,
    track.normals,
    halfWidth + 0.55,
    1.05,
    0.85
  );
  group.add(innerBarrier, outerBarrier);

  // 4. Checkered Start/Finish Strip at (0, 0.025, -170)
  const finishZ = -170.0;
  const checkerTex = createCheckerTexture(maxAniso);
  const finishGeo = new THREE.PlaneGeometry(trackWidth - 1.2, 3.2);
  finishGeo.rotateX(-Math.PI / 2);
  finishGeo.rotateY(Math.PI / 2);
  const finishMat = new THREE.MeshStandardMaterial({
    map: checkerTex,
    roughness: 0.7,
    polygonOffset: true,
    polygonOffsetFactor: -1,
    polygonOffsetUnits: -1,
  });
  const finishLine = new THREE.Mesh(finishGeo, finishMat);
  finishLine.position.set(0, 0.025, finishZ);
  finishLine.receiveShadow = true;
  group.add(finishLine);

  // 5. Apex / corner marker pylons (36 around circuit)
  const pylonGeo = new THREE.CylinderGeometry(0.28, 0.42, 1.35, 10);
  const pylonMat = new THREE.MeshStandardMaterial({
    color: 0xf97316,
    emissive: 0x7c2d12,
    emissiveIntensity: 0.35,
    roughness: 0.4,
  });
  const pylonInst = new THREE.InstancedMesh(pylonGeo, pylonMat, 40);
  const dummy = new THREE.Object3D();
  let pIdx = 0;
  const step = Math.max(1, Math.floor(track.centerline.length / 36));
  for (let i = 0; i < track.centerline.length && pIdx < 40; i += step) {
    const p = track.centerline[i];
    const nrm = track.normals[i];
    dummy.position.set(p.x + nrm.x * (halfWidth + 1.15), 0.65, p.z + nrm.z * (halfWidth + 1.15));
    dummy.updateMatrix();
    pylonInst.setMatrixAt(pIdx++, dummy.matrix);
  }
  pylonInst.count = pIdx;
  pylonInst.computeBoundingSphere();
  pylonInst.castShadow = true;
  group.add(pylonInst);

  return group;
}
