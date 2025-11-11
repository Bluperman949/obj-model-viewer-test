const std = @import("std");
const zm = @import("zm");

const MeshError = error{
  ObjParseError,
};

pub const Index = u16;
pub const Vertex = struct {
  pos: zm.Vec3f,

  pub fn init(pos: zm.Vec3f) Vertex {
    return .{
      .pos = pos,
    };
  }
};

vertices: []const Vertex,
indices: []const Index,
uses_quads: bool,

pub fn init(vertices: []const Vertex, indices: []const Index, uses_quads: bool) @This() {
  return .{
    .vertices = vertices,
    .indices = indices,
    .uses_quads = uses_quads
  };
}

pub fn fromObjFile(comptime path_str: []const u8) !@This() {
  const file = try std.fs.cwd().openFile(path_str, .{ .mode = .read_only });
  defer file.close();
  const reader = file.reader();

  const alloc = std.heap.page_allocator;
  var vertices: std.ArrayList(Vertex) = .init(alloc);
  var indices: std.ArrayList(Index) = .init(alloc);
  defer vertices.deinit();
  defer indices.deinit();

  var buf: [256]u8 = undefined;
  var spaces: [3]usize = undefined;
  var line_number: u32 = 0;

  while (true) {
    const line_opt = try reader.readUntilDelimiterOrEof(&buf, '\n');
    const line = if (line_opt) |line| line else break;
    line_number += 1;
    if (line.len == 0) continue;
    errdefer std.log.err("Parse error on line {d}: '{s}'\n", .{line_number, line});

    switch (line[0]) {
      'v' => {
        const slices = try splitBySpaces(line, &spaces);
        try vertices.append(Vertex.init(.{
          try std.fmt.parseFloat(f32, slices[0]),
          try std.fmt.parseFloat(f32, slices[1]),
          try std.fmt.parseFloat(f32, slices[2]),
        }));
      },
      'f' => {
        const slices = try splitBySpaces(line, &spaces);
        try indices.appendSlice(&.{
          try std.fmt.parseInt(Index, slices[2], 10) - 1,
          try std.fmt.parseInt(Index, slices[1], 10) - 1,
          try std.fmt.parseInt(Index, slices[0], 10) - 1,
        });
      },
      '#' => continue,
      else => return error.ObjParseError,
    }
  }

  return .{
    .vertices = try vertices.allocator.dupe(Vertex, vertices.items),
    .indices = try indices.allocator.dupe(Index, indices.items),
    .uses_quads = false,
  };
}

fn splitBySpaces(line: []const u8, spaces: *[3]usize) ![3][]const u8 {
  var i_spaces: u8 = 0;
  for (line, 0..) |char, i_line| {
    if (char == ' ') {
      spaces[i_spaces] = i_line + 1;
      i_spaces += 1;
    }
  }

  if (i_spaces != 3) return error.ObjParseError;

  return .{
    line[spaces[0]..spaces[1]-1],
    line[spaces[1]..spaces[2]-1],
    line[spaces[2]..],
  };
}
