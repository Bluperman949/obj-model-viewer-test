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
