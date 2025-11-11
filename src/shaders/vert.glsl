#version 450 core

uniform mat4 m_Proj;
uniform mat4 m_View;
uniform mat4 m_Model;

in vec3 a_Position;

out vec3 v_Color;

void main() {
  gl_Position = m_Proj * m_View * m_Model * vec4(a_Position, 1.0);
  v_Color = a_Position / 3 + 0.5;
}
