const std = @import("std");
const engine = @import("engine.zig");
const zm = @import("zm");

const Mesh = @import("Mesh.zig");

pub fn main() !void {
  try engine.init("OBJ Model Viewer");
  defer engine.deinit();

  const mesh = try Mesh.fromObjFile("res/cow-nonormals.obj");
  _= try engine.registerMesh(mesh);

  while (engine.shouldUpdate()) {
    engine.update();
  }
}

// experimentation stuff

fn radial_vertex(n: f32, s: f32) Mesh.Vertex {
  const vec_norm = zm.Vec3f{std.math.cos(n * std.math.pi), std.math.sin(n * std.math.pi), 0.0};
  return Mesh.Vertex.init(zm.vec.scale(vec_norm, std.math.sqrt(s)));
}

const mesh_hexagon = Mesh.init(
  &.{
    .init(.{0, 0, 0}),
    radial_vertex(0.000, 1.0),
    radial_vertex(0.333, 1.0),
    radial_vertex(0.666, 1.0),
    radial_vertex(1.000, 1.0),
    radial_vertex(1.333, 1.0),
    radial_vertex(1.666, 1.0),
    radial_vertex(2.000, 1.0),
},
&.{
  0, 1, 2,
  0, 2, 3,
  0, 3, 4,
  0, 4, 5,
  0, 5, 6,
  0, 6, 1,
    },
    false
);
const mesh_cube = Mesh.init(
  &.{
    .init(.{-1, -1, -1}),
    .init(.{-1, -1,  1}),
    .init(.{ 1, -1, -1}),
    .init(.{ 1, -1,  1}),
    .init(.{-1,  1, -1}),
    .init(.{-1,  1,  1}),
    .init(.{ 1,  1, -1}),
    .init(.{ 1,  1,  1}),
},
&.{
  0, 1, 3, 2,
  0, 2, 6, 4,
  2, 3, 7, 6,
  3, 1, 5, 7,
  1, 0, 4, 5,
  4, 6, 7, 5,
    },
    true
);
