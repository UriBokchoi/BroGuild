shader_type spatial;
// Encima del jugador en modo diablo (material_overlay): lo tiñe de rojo mezclando, no sumando (sumar
// rojo a un cuerpo azul lo deja rosa), con la luz de siempre, y le da un borde encendido que late.
render_mode blend_mix, depth_draw_never, cull_back;

uniform vec4 tint : source_color = vec4(0.7, 0.04, 0.02, 1.0);
// Cuánto tapa el color de debajo (1 = todo rojo).
uniform float tint_amount : hint_range(0.0, 1.0) = 0.7;
uniform vec4 rim_color : source_color = vec4(1.0, 0.35, 0.05, 1.0);
// Lo fino del borde (más alto, más fino) y cuánto brilla.
uniform float rim_power = 2.0;
uniform float rim_energy = 2.0;
uniform float pulse_speed = 9.0;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float pulse = 0.75 + 0.25 * sin(TIME * pulse_speed);
	ALBEDO = tint.rgb;
	ROUGHNESS = 0.6;
	EMISSION = rim_color.rgb * rim * rim_energy * pulse;
	ALPHA = clamp(tint_amount + rim, 0.0, 1.0);
}
