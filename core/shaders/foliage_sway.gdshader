shader_type canvas_item;

uniform float sway_speed = 1.6;
uniform float sway_amp = 2.0;

void vertex() {
	float mask = clamp(1.0 - UV.y, 0.0, 1.0);
	VERTEX.x += sin(TIME * sway_speed + VERTEX.y * 0.04 + VERTEX.x * 0.03) * sway_amp * mask;
}
