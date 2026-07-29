const std = @import("std");
const gl = @import("gl");
const glfw = @import("zglfw");
const zm = @import("zm");

const Mesh = @import("Mesh.zig");

const GLError = error {
  ProcInitFailed,
  ProgramCreationFailed,
  ShaderCompilationFailed,
  ProgramLinkingFailed,
};

var window: *glfw.Window = undefined;
var gl_procs: gl.ProcTable = undefined;
var shader_program: c_uint = undefined;
var vert_shader: c_uint = undefined;
var frag_shader: c_uint = undefined;

var mat_proj: zm.Mat4f = undefined;
var mat_view: zm.Mat4f = undefined;
var mat_proj_loc: c_int = undefined;
var mat_view_loc: c_int = undefined;
var mat_model_loc: c_int = undefined;

var pitch: f32 = 0;
var yaw: f32 = 0;
var zoom: f32 = 4;
var dt_last: f64 = 0;

var info_buf: [512:0]u8 = undefined;
var success: c_uint = undefined;

var meshes: std.ArrayList(RegisteredMesh) = undefined;

const MeshGLHandles = packed struct {
  vao: c_uint,
  vbo: c_uint,
  ibo: c_uint,
  mat_model: c_uint,

  fn toArrayPtr(self: *MeshGLHandles) [*]c_uint {
    // I feel like I could do this a smarter way, but... ehh
    return @ptrCast(self);
  }
};

const RegisteredMesh = struct {
  handles: MeshGLHandles,
  len: c_int,
  uses_quads: bool,

  pub fn deinit(self: *RegisteredMesh) void {
    const handles_ptr = self.handles.toArrayPtr();
    gl.DeleteVertexArrays(1, handles_ptr[0..1]);
    gl.DeleteBuffers(2, handles_ptr[1..3]);
  }
};

pub fn registerMesh(mesh: Mesh) !usize {
  var handles: MeshGLHandles = undefined;
  const handles_ptr = handles.toArrayPtr();
  gl.GenVertexArrays(1, handles_ptr[0..1]);
  gl.GenBuffers(2, handles_ptr[1..3]);

  gl.BindVertexArray(handles.vao);

  const vertices_size: c_uint = @intCast(@sizeOf(Mesh.Vertex) * mesh.vertices.len);
  gl.BindBuffer(gl.ARRAY_BUFFER, handles.vbo);
  gl.BufferData(gl.ARRAY_BUFFER, vertices_size, mesh.vertices.ptr, gl.STATIC_DRAW);

  const indices_size: c_uint = @intCast(@sizeOf(Mesh.Index) * mesh.indices.len);
  gl.BindBuffer(gl.ELEMENT_ARRAY_BUFFER, handles.ibo);
  gl.BufferData(gl.ELEMENT_ARRAY_BUFFER, indices_size, mesh.indices.ptr, gl.STATIC_DRAW);

  const pos_attrib: c_uint = @intCast(gl.GetAttribLocation(shader_program, "a_Position"));
  gl.VertexAttribPointer(pos_attrib, 3, gl.FLOAT, gl.FALSE, @sizeOf(Mesh.Vertex), 0);
  gl.EnableVertexAttribArray(pos_attrib);

  gl.BindVertexArray(0);
  gl.BindBuffer(gl.ARRAY_BUFFER, 0);
  gl.BindBuffer(gl.ELEMENT_ARRAY_BUFFER, 0);

  const reg_id: usize = meshes.items.len;
  try meshes.append(RegisteredMesh{
    .handles = handles,
    .len = @intCast(mesh.indices.len),
    .uses_quads = mesh.uses_quads
  });

  return reg_id;
}

fn registerShader(shader_type: comptime_int, comptime shader_name: []const u8) !c_uint {
  const src = @embedFile("shaders/" ++ shader_name ++ ".glsl");
  const shader = gl.CreateShader(shader_type);
  gl.ShaderSource(shader, 1, &.{ src }, &.{ src.len });
  gl.CompileShader(shader);
  gl.GetShaderiv(shader, gl.COMPILE_STATUS, @ptrCast(&success));
  if (success == gl.FALSE) {
    gl.GetShaderInfoLog(shader, info_buf.len, null, &info_buf);
    std.log.err("{s}", .{info_buf});
    return error.ShaderCompilationFailed;
  }
  gl.AttachShader(shader_program, shader);
  return shader;
}

pub fn init(window_title: [:0]const u8) !void {
  // mesh loading prep
  const page_alloc = std.heap.page_allocator;
  meshes = .init(page_alloc);

  // window init
  try glfw.init();
  glfw.windowHint(glfw.Resizable, gl.FALSE);
  glfw.windowHint(glfw.RefreshRate, 30);
  window = try glfw.createWindow(1000, 1000, window_title, null, null);
  glfw.makeContextCurrent(window);

  // gl init
  if (!gl_procs.init(glfw.getProcAddress)) return error.ProcInitFailed;
  gl.makeProcTableCurrent(&gl_procs);

  gl.Enable(gl.CULL_FACE);
  gl.CullFace(gl.BACK);
  gl.FrontFace(gl.CW);

  gl.DepthFunc(gl.LESS);
  gl.Enable(gl.DEPTH_TEST);

  // shader setup
  shader_program = gl.CreateProgram();
  if (shader_program == 0) return error.ProgramCreationFailed;
  errdefer gl.DeleteProgram(shader_program);

  vert_shader = try registerShader(gl.VERTEX_SHADER, "vert");
  frag_shader = try registerShader(gl.FRAGMENT_SHADER, "frag");
 
  gl.LinkProgram(shader_program);
  gl.GetProgramiv(shader_program, gl.LINK_STATUS, @ptrCast(&success));
  if (success == gl.FALSE) {
    gl.GetProgramInfoLog(shader_program, info_buf.len, null, &info_buf);
    std.log.err("{s}", .{info_buf});
    return error.ProgramLinkingFailed;
  }

  // transform matrices
  mat_proj = zm.Mat4f.perspective(std.math.degreesToRadians(60.0), 1.0, 0.05, 100);
  mat_proj_loc = gl.GetUniformLocation(shader_program, "m_Proj");
  mat_view_loc = gl.GetUniformLocation(shader_program, "m_View");
  mat_model_loc = gl.GetUniformLocation(shader_program, "m_Model");

  // get ready to draw
  gl.ClearColor(0.1, 0.1, 0.1, 1.0);
}

pub fn deinit() void {
  for (meshes.items) |*mesh| mesh.deinit();
  meshes.deinit();
  gl.DeleteShader(vert_shader);
  gl.DeleteShader(frag_shader);
  glfw.destroyWindow(window);
  glfw.terminate();
}

pub fn shouldUpdate() bool {
  return !glfw.windowShouldClose(window);
}

fn handleInput() void {
  if (glfw.getKey(window, glfw.KeyEscape) == glfw.Press)
    glfw.setWindowShouldClose(window, true);

  const time = glfw.getTime();
  const dt = time - dt_last;
  dt_last = time;
  const speed_rot: f32 = @floatCast(dt * 2);
  const speed_zoom: f32 = speed_rot * 5;

  if (glfw.getKey(window, glfw.KeyW) == glfw.Press) pitch += speed_rot;
  if (glfw.getKey(window, glfw.KeyS) == glfw.Press) pitch -= speed_rot;
  if (glfw.getKey(window, glfw.KeyA) == glfw.Press) yaw += speed_rot;
  if (glfw.getKey(window, glfw.KeyD) == glfw.Press) yaw -= speed_rot;
  if (glfw.getKey(window, glfw.KeyI) == glfw.Press) zoom -= speed_zoom;
  if (glfw.getKey(window, glfw.KeyO) == glfw.Press) zoom += speed_zoom;

  pitch = std.math.clamp(pitch, -std.math.pi/2.0, std.math.pi/2.0);
  zoom = std.math.clamp(zoom, 1, 20);
}

pub fn update(render: fn () void) void {
  glfw.pollEvents();
  handleInput();

  gl.Clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);

  gl.UseProgram(shader_program);
  defer gl.UseProgram(0);

  const mat_zoom: zm.Mat4f = .translation(0, 0, -zoom);
  const mat_pitch: zm.Mat4f = .rotation(.{1, 0, 0}, pitch);
  const mat_yaw: zm.Mat4f = .rotation(.{0, 1, 0}, yaw);
  mat_view = .multiply(mat_zoom, .multiply(mat_pitch, mat_yaw));

  gl.UniformMatrix4fv(mat_view_loc, 1, gl.TRUE, @ptrCast(&mat_view));
  gl.UniformMatrix4fv(mat_proj_loc, 1, gl.TRUE, @ptrCast(&mat_proj));

  render();

  glfw.swapBuffers(window);
}

pub fn drawMesh(id: usize, pos: zm.Vec3f) void {
  const mesh = meshes.items[id];

  const mat_model = zm.Mat4f.translationVec3(pos);
  gl.UniformMatrix4fv(mat_model_loc, 1, gl.TRUE, @ptrCast(&mat_model));

  gl.BindVertexArray(mesh.handles.vao);
  defer gl.BindVertexArray(0);

  gl.DrawElements(
    if (mesh.uses_quads) gl.QUADS else gl.TRIANGLES,
    mesh.len, gl.UNSIGNED_SHORT, 0
  );
}
