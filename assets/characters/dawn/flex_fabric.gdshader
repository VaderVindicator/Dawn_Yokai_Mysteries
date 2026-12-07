shader_type spatial;
render_mode diffuse_burley;
uniform vec4 fabric_color : source_color = vec4(0.7, 0.54, 0.76, 1.0);
uniform float bend = 0.0;
uniform float joint_y = -0.205;
uniform float blend_width = 0.085;
void vertex() {
    float w = 1.0 - smoothstep(joint_y - blend_width, joint_y + blend_width, VERTEX.y);
    float angle = bend;
    float c = cos(angle);
    float s = sin(angle);
    vec2 yz = VERTEX.yz - vec2(joint_y, 0.0);
    vec2 rotated = vec2(c * yz.x - s * yz.y, s * yz.x + c * yz.y);
    VERTEX.yz = mix(yz, rotated, w) + vec2(joint_y, 0.0);
    NORMAL.yz = mix(NORMAL.yz, vec2(c * NORMAL.y - s * NORMAL.z, s * NORMAL.y + c * NORMAL.z), w);
    NORMAL = normalize(NORMAL);
}
void fragment() {
    ALBEDO = fabric_color.rgb;
    ROUGHNESS = 0.83;
}
