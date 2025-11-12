const std = @import("std");
const engine = @import("engine.zig");
const zm = @import("zm");
const nfd = @import("nfd");

const Mesh = @import("Mesh.zig");

var mesh_id: usize = undefined;

pub fn main() !void {
  try engine.init("OBJ Model Viewer");
  defer engine.deinit();

  var mesh: ?Mesh = null;
  while (mesh == null) {
    mesh = openObjFile();
  }
  mesh_id = try engine.registerMesh(mesh.?);

  while (engine.shouldUpdate()) {
    engine.update(render);
  }
}

fn render() void {
  engine.drawMesh(mesh_id, @splat(0));
}

fn openObjFile() ?Mesh {
  const path_opt = nfd.openFileDialog(null, ".") catch null;
  if (path_opt) |path|
    return Mesh.fromObjFile(path) catch null;
  return null;
}
