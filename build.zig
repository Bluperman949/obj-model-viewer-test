const std = @import("std");

pub fn build(b: *std.Build) !void {
  const target = b.standardTargetOptions(.{});
  const optimize = b.standardOptimizeOption(.{});

  // exe
  const exe_mod = b.addModule("obj-model-viewer", .{
    .root_source_file = b.path("src/main.zig"),
    .link_libc = true,
    .target = target, .optimize = optimize,
  });
  const exe = b.addExecutable(.{
    .name = "obj-model-viewer",
    .root_module = exe_mod,
  });

  // glfw bindings
  exe_mod.linkSystemLibrary("GLFW3", .{});
  const zglfw = b.dependency("zglfw", .{
    .target = target, .optimize = optimize,
  });
  exe_mod.addImport("zglfw", zglfw.module("glfw"));

  // opengl bindings
  const gl = @import("zigglgen").generateBindingsModule(b, .{
    .api = .gl,
    .version = .@"4.5",
    .profile = .core,
    .extensions = &.{  }
  });
  exe_mod.addImport("gl", gl);

  // zig math
  const zm = b.dependency("zm", .{
    .target = target, .optimize = optimize,
  });
  const zm_mod = zm.module("zm");
  exe_mod.addImport("zm", zm_mod);

  // file picker
  const nfd = b.dependency("nfdzig", .{
    .target = target, .optimize = optimize,
  });
  const nfd_mod = nfd.module("nfd");
  exe_mod.addImport("nfd", nfd_mod);

  // yippee
  b.installArtifact(exe);

  // run command
  const run_exe = b.addRunArtifact(exe);
  if (b.args) |args| run_exe.addArgs(args);
  run_exe.step.dependOn(b.getInstallStep());
  const run_step = b.step("run", "Run the app");
  run_step.dependOn(&run_exe.step);
}
