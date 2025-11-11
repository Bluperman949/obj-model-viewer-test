#version 450 core

out vec4 frag_color;
in vec3 v_Color;

void main() {
  frag_color = vec4(v_Color, 1.0);
}
