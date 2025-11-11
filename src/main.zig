const std = @import("std");
const engine = @import("engine.zig");
const zm = @import("zm");

const Mesh = @import("Mesh.zig");

var mesh_id: usize = undefined;

pub fn main() !void {
  try engine.init("OBJ Model Viewer");
  defer engine.deinit();

  const mesh = try Mesh.fromObjFile("res/cow-nonormals.obj");
  mesh_id = try engine.registerMesh(mesh);

  while (engine.shouldUpdate()) {
    engine.update(render);
  }
}

fn render() void {
  engine.drawMesh(mesh_id, @splat(0));
}
