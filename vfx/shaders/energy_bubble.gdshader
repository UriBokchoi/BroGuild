shader_type spatial;
// Burbuja de energía (la Luz sagrada del Paladín): solo se ve el borde, que brilla de «color» y late
// suave; el centro es transparente y se suma a lo de detrás.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.82, 0.35, 1.0);
uniform float intensity = 1.4;
// Lo fino que es el borde (más, más fino).
uniform float rim_power = 2.5;
// Latidos por segundo y cuánto baja al latir (0–1).
uniform float pulse_rate = 1.5;
uniform float pulse_depth = 0.25;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float pulse = 1.0 - pulse_depth * (0.5 + 0.5 * sin(TIME * pulse_rate * TAU));
	ALBEDO = color.rgb * intensity;
	ALPHA = rim * color.a * pulse;
}
