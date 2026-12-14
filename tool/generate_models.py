#!/usr/bin/env python3
"""Pembuat model low-poly glTF 2.0 (.glb) secara prosedural untuk Indo Strike.

Model sengaja dibuat dari primitif sederhana supaya ringan di HP dan bebas
masalah lisensi. Untuk mengganti dengan hasil Blender / TripoSG / Meshy,
cukup timpa file .glb dengan nama yang sama (lihat docs/ASSET_REFERENCES.md).
"""

from __future__ import annotations

import json
import math
import struct
from pathlib import Path

import numpy as np

BLUE = (0.10, 0.45, 0.85)
GOLD = (1.00, 0.79, 0.12)
WATER = (0.32, 0.74, 0.96)
SARUNG = (0.10, 0.30, 0.56)
RED = (0.84, 0.15, 0.15)
WOOD = (0.72, 0.52, 0.25)
BAMBOO = (0.82, 0.68, 0.35)
STEEL = (0.72, 0.74, 0.78)
DARK = (0.20, 0.09, 0.06)
PLASTIC = (0.95, 0.35, 0.20)
GREEN = (0.30, 0.80, 0.45)
PINK = (0.98, 0.86, 0.90)
SKIN = (0.94, 0.72, 0.55)
WHITE = (0.96, 0.96, 0.94)


class MeshBuilder:
    def __init__(self) -> None:
        self.positions: list[tuple[float, float, float]] = []
        self.normals: list[tuple[float, float, float]] = []
        self.colors: list[tuple[float, float, float]] = []
        self.indices: list[int] = []

    def _append(self, vertices, normals, triangles, color, transform: np.ndarray | None) -> None:
        base = len(self.positions)
        rotation = transform[:3, :3] if transform is not None else np.eye(3)
        offset = transform[:3, 3] if transform is not None else np.zeros(3)
        for vertex, normal in zip(vertices, normals):
            p = rotation @ np.asarray(vertex, dtype=float) + offset
            n = rotation @ np.asarray(normal, dtype=float)
            norm = np.linalg.norm(n)
            self.positions.append(tuple(p.tolist()))
            self.normals.append(tuple((n / (norm or 1)).tolist()))
            self.colors.append(color)
        self.indices.extend(base + i for i in triangles)

    @staticmethod
    def transform(translate=(0, 0, 0), rotate=(0, 0, 0), scale=(1, 1, 1)) -> np.ndarray:
        rx, ry, rz = rotate
        cx, sx = math.cos(rx), math.sin(rx)
        cy, sy = math.cos(ry), math.sin(ry)
        cz, sz = math.cos(rz), math.sin(rz)
        rot_x = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
        rot_y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
        rot_z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
        matrix = np.eye(4)
        matrix[:3, :3] = (rot_z @ rot_y @ rot_x) @ np.diag(scale)
        matrix[:3, 3] = translate
        return matrix

    def box(self, w, h, d, color, translate=(0, 0, 0), rotate=(0, 0, 0)) -> None:
        x, y, z = w / 2, h / 2, d / 2
        vertices = [
            (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z),
            (-x, -y, -z), (-x, y, -z), (x, y, -z), (x, -y, -z),
            (-x, y, z), (x, y, z), (x, y, -z), (-x, y, -z),
            (-x, -y, z), (-x, -y, -z), (x, -y, -z), (x, -y, z),
            (x, -y, z), (x, -y, -z), (x, y, -z), (x, y, z),
            (-x, -y, z), (-x, y, z), (-x, y, -z), (-x, -y, -z),
        ]
        normals = (
            [(0, 0, 1)] * 4 + [(0, 0, -1)] * 4 + [(0, 1, 0)] * 4 +
            [(0, -1, 0)] * 4 + [(1, 0, 0)] * 4 + [(-1, 0, 0)] * 4
        )
        triangles = []
        for face in range(6):
            b = face * 4
            triangles.extend((b, b + 1, b + 2, b, b + 2, b + 3))
        self._append(vertices, normals, triangles, color, self.transform(translate, rotate))

    def cylinder(self, r_bottom, r_top, height, color, segments=12, translate=(0, 0, 0), rotate=(0, 0, 0), capped=True) -> None:
        vertices: list[tuple[float, float, float]] = []
        normals: list[tuple[float, float, float]] = []
        triangles: list[int] = []
        half = height / 2
        for i in range(segments):
            a0, a1 = i * 2 * math.pi / segments, (i + 1) * 2 * math.pi / segments
            c0, s0, c1, s1 = math.cos(a0), math.sin(a0), math.cos(a1), math.sin(a1)
            b = len(vertices)
            vertices.extend([
                (c0 * r_bottom, -half, s0 * r_bottom), (c1 * r_bottom, -half, s1 * r_bottom),
                (c1 * r_top, half, s1 * r_top), (c0 * r_top, half, s0 * r_top),
            ])
            normals.extend([(c0, 0.15, s0), (c1, 0.15, s1), (c1, 0.15, s1), (c0, 0.15, s0)])
            triangles.extend((b, b + 1, b + 2, b, b + 2, b + 3))
        if capped:
            for y, radius, sign in ((half, r_top, 1), (-half, r_bottom, -1)):
                center = len(vertices)
                vertices.append((0, y, 0))
                normals.append((0, sign, 0))
                for i in range(segments):
                    a0, a1 = i * 2 * math.pi / segments, (i + 1) * 2 * math.pi / segments
                    b = len(vertices)
                    vertices.extend([
                        (math.cos(a0) * radius, y, math.sin(a0) * radius),
                        (math.cos(a1) * radius, y, math.sin(a1) * radius),
                    ])
                    normals.extend([(0, sign, 0), (0, sign, 0)])
                    if sign > 0:
                        triangles.extend((center, b, b + 1))
                    else:
                        triangles.extend((center, b + 1, b))
        self._append(vertices, normals, triangles, color, self.transform(translate, rotate))

    def sphere(self, radius, color, rings=6, segments=10, translate=(0, 0, 0)) -> None:
        vertices, normals, triangles = [], [], []
        for r in range(rings + 1):
            phi = r * math.pi / rings
            for s in range(segments + 1):
                theta = s * 2 * math.pi / segments
                n = (math.sin(phi) * math.cos(theta), math.cos(phi), math.sin(phi) * math.sin(theta))
                vertices.append(tuple(v * radius for v in n))
                normals.append(n)
        stride = segments + 1
        for r in range(rings):
            for s in range(segments):
                a = r * stride + s
                b = (r + 1) * stride + s
                triangles.extend((a, b, a + 1, a + 1, b, b + 1))
        self._append(vertices, normals, triangles, color, self.transform(translate))

    def torus(self, major, minor, color, segments=20, sides=8, translate=(0, 0, 0), rotate=(0, 0, 0)) -> None:
        vertices, normals, triangles = [], [], []
        for i in range(segments + 1):
            u = i * 2 * math.pi / segments
            for j in range(sides + 1):
                v = j * 2 * math.pi / sides
                n = (math.cos(u) * math.cos(v), math.sin(v), math.sin(u) * math.cos(v))
                vertices.append(((major + minor * math.cos(v)) * math.cos(u), minor * math.sin(v), (major + minor * math.cos(v)) * math.sin(u)))
                normals.append(n)
        stride = sides + 1
        for i in range(segments):
            for j in range(sides):
                a = i * stride + j
                b = (i + 1) * stride + j
                triangles.extend((a, b, a + 1, a + 1, b, b + 1))
        self._append(vertices, normals, triangles, color, self.transform(translate, rotate))


def write_glb(path: Path, mesh: MeshBuilder, name: str) -> None:
    positions = np.asarray(mesh.positions, dtype="<f4")
    normals = np.asarray(mesh.normals, dtype="<f4")
    colors = np.asarray(mesh.colors, dtype="<f4")
    indices = np.asarray(mesh.indices, dtype="<u2")
    if len(indices) % 3:
        raise ValueError(f"{name}: jumlah index bukan kelipatan 3")

    chunks = [positions.tobytes(), normals.tobytes(), colors.tobytes(), indices.tobytes()]
    binary = bytearray()
    views = []
    for chunk in chunks:
        while len(binary) % 4:
            binary.append(0)
        views.append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(chunk)})
        binary.extend(chunk)
    while len(binary) % 4:
        binary.append(0)

    gltf = {
        "asset": {"version": "2.0", "generator": "Indo Strike procedural low-poly generator"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": name}],
        "meshes": [{"name": name, "primitives": [{
            "attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2},
            "indices": 3,
            "material": 0,
            "mode": 4,
        }]}],
        "materials": [{
            "name": "kartun",
            "pbrMetallicRoughness": {
                "baseColorFactor": [1, 1, 1, 1],
                "metallicFactor": 0.0,
                "roughnessFactor": 0.85,
            },
            "doubleSided": True,
        }],
        "buffers": [{"byteLength": len(binary)}],
        "bufferViews": views,
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(positions), "type": "VEC3",
             "min": positions.min(axis=0).tolist(), "max": positions.max(axis=0).tolist()},
            {"bufferView": 1, "componentType": 5126, "count": len(normals), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": len(colors), "type": "VEC3"},
            {"bufferView": 3, "componentType": 5123, "count": len(indices), "type": "SCALAR"},
        ],
    }
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    json_bytes += b" " * ((4 - len(json_bytes) % 4) % 4)
    total = 12 + 8 + len(json_bytes) + 8 + len(binary)
    header = struct.pack("<4sII", b"glTF", 2, total)
    json_chunk = struct.pack("<I4s", len(json_bytes), b"JSON") + json_bytes
    bin_chunk = struct.pack("<I4s", len(binary), b"BIN\x00") + bytes(binary)
    path.write_bytes(header + json_chunk + bin_chunk)


def sendal(color) -> MeshBuilder:
    m = MeshBuilder()
    m.box(0.14, 0.035, 0.31, color, translate=(0, 0, 0))
    m.box(0.025, 0.022, 0.15, WHITE, translate=(-0.035, 0.035, -0.07), rotate=(0, 0.35, 0))
    m.box(0.025, 0.022, 0.15, WHITE, translate=(0.035, 0.035, -0.07), rotate=(0, -0.35, 0))
    m.cylinder(0.018, 0.018, 0.05, color, 8, translate=(0, 0.035, -0.125))
    return m


def galon() -> MeshBuilder:
    m = MeshBuilder()
    m.cylinder(0.165, 0.165, 0.40, WATER, 16)
    m.cylinder(0.165, 0.075, 0.09, WATER, 16, translate=(0, 0.245, 0))
    m.cylinder(0.058, 0.058, 0.075, WATER, 12, translate=(0, 0.325, 0))
    m.cylinder(0.064, 0.064, 0.035, BLUE, 12, translate=(0, 0.375, 0))
    m.box(0.20, 0.10, 0.006, WHITE, translate=(0, 0.02, 0.166))
    m.box(0.14, 0.025, 0.008, BLUE, translate=(0, 0.02, 0.171))
    return m


def sarung() -> MeshBuilder:
    m = MeshBuilder()
    m.box(0.44, 0.028, 0.44, SARUNG)
    for i, color in enumerate((RED, WHITE, (0.16, 0.48, 0.24))):
        m.box(0.44, 0.006, 0.035, color, translate=(0, 0.017, -0.14 + i * 0.14))
    for i in range(3):
        m.box(0.03, 0.006, 0.44, GOLD, translate=(-0.15 + i * 0.15, 0.018, 0))
    return m


def sapu() -> MeshBuilder:
    m = MeshBuilder()
    m.cylinder(0.018, 0.022, 0.72, WOOD, 8, translate=(0, 0.18, 0))
    m.cylinder(0.035, 0.035, 0.06, BAMBOO, 8, translate=(0, 0.55, 0))
    for i in range(11):
        angle = i * 2 * math.pi / 11
        m.cylinder(0.008, 0.003, 0.28, BAMBOO, 5,
                   translate=(math.cos(angle) * 0.035, -0.30, math.sin(angle) * 0.035),
                   rotate=(math.sin(angle) * 0.16, 0, -math.cos(angle) * 0.16))
    return m


def ember() -> MeshBuilder:
    m = MeshBuilder()
    m.cylinder(0.13, 0.17, 0.22, PLASTIC, 14)
    m.cylinder(0.17, 0.17, 0.018, (1.0, 0.55, 0.35), 14, translate=(0, 0.115, 0))
    m.torus(0.155, 0.012, STEEL, 20, 6, translate=(0, 0.25, 0), rotate=(math.pi / 2, 0, 0))
    return m


def gayung() -> MeshBuilder:
    m = MeshBuilder()
    m.cylinder(0.085, 0.10, 0.10, GREEN, 12, translate=(0, 0, 0))
    m.cylinder(0.095, 0.095, 0.012, (0.20, 0.65, 0.35), 12, translate=(0, 0.055, 0))
    m.box(0.026, 0.026, 0.24, GREEN, translate=(0, 0.01, 0.20))
    return m


def panci() -> MeshBuilder:
    m = MeshBuilder()
    m.cylinder(0.17, 0.18, 0.13, STEEL, 16)
    m.cylinder(0.175, 0.175, 0.012, (0.85, 0.86, 0.88), 16, translate=(0, 0.07, 0))
    m.box(0.16, 0.025, 0.035, DARK, translate=(0.24, 0.03, 0))
    m.box(0.16, 0.025, 0.035, DARK, translate=(-0.24, 0.03, 0))
    return m


def botol_kecap() -> MeshBuilder:
    m = MeshBuilder()
    m.cylinder(0.05, 0.05, 0.16, DARK, 12, translate=(0, -0.04, 0))
    m.cylinder(0.05, 0.022, 0.06, DARK, 12, translate=(0, 0.07, 0))
    m.cylinder(0.024, 0.024, 0.04, RED, 10, translate=(0, 0.12, 0))
    m.box(0.075, 0.07, 0.006, WHITE, translate=(0, -0.045, 0.05))
    return m


def karet_gelang() -> MeshBuilder:
    m = MeshBuilder()
    m.torus(0.085, 0.012, (0.95, 0.25, 0.40), 22, 7)
    return m


def bantal_guling() -> MeshBuilder:
    m = MeshBuilder()
    m.cylinder(0.11, 0.11, 0.42, PINK, 14, rotate=(0, 0, math.pi / 2))
    m.cylinder(0.115, 0.115, 0.02, WHITE, 14, translate=(0.21, 0, 0), rotate=(0, 0, math.pi / 2))
    m.cylinder(0.115, 0.115, 0.02, WHITE, 14, translate=(-0.21, 0, 0), rotate=(0, 0, math.pi / 2))
    return m


def hands(mirror: bool) -> MeshBuilder:
    m = MeshBuilder()
    sign = -1 if mirror else 1
    m.box(0.32, 0.10, 0.36, SKIN, translate=(0, 0, 0))
    for i in range(4):
        m.box(0.06, 0.07, 0.19, SKIN, translate=(sign * (-0.105 + i * 0.07), 0.01, -0.25))
    m.box(0.08, 0.075, 0.16, SKIN, translate=(sign * 0.19, 0.01, -0.02), rotate=(0, sign * 0.5, 0))
    m.box(0.30, 0.055, 0.18, (0.85, 0.60, 0.42), translate=(0, -0.03, 0.24))
    return m


def drop_box() -> MeshBuilder:
    m = MeshBuilder()
    m.box(0.32, 0.32, 0.32, (0.85, 0.62, 0.18))
    m.box(0.34, 0.05, 0.05, GOLD, translate=(0, 0.17, 0))
    m.box(0.05, 0.05, 0.34, GOLD, translate=(0, 0.17, 0))
    m.box(0.06, 0.34, 0.05, RED, translate=(0, 0, 0.17))
    return m


def build_models(folder: Path) -> int:
    models = {
        "sarung.glb": sarung(),
        "sendal.glb": sendal(BLUE),
        "sendal_emas.glb": sendal(GOLD),
        "galon.glb": galon(),
        "sapu.glb": sapu(),
        "ember.glb": ember(),
        "gayung.glb": gayung(),
        "panci.glb": panci(),
        "botol_kecap.glb": botol_kecap(),
        "karet_gelang.glb": karet_gelang(),
        "bantal_guling.glb": bantal_guling(),
        "hands_left.glb": hands(mirror=False),
        "hands_right.glb": hands(mirror=True),
        "drop_box.glb": drop_box(),
    }
    for name, mesh in models.items():
        write_glb(folder / name, mesh, name.removesuffix(".glb"))
    return len(models)


if __name__ == "__main__":
    import sys
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("assets/models")
    target.mkdir(parents=True, exist_ok=True)
    print(f"models: {build_models(target)} GLB -> {target}")
