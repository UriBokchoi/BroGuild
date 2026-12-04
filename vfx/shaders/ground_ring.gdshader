shader_type spatial;
// Aro en el suelo: la onda del salto del jefe (que se abre), el aviso de dónde va a caer y el brillo
// de los power-ups. Va en un PlaneMesh de 2 × 2 escalado al radio: el aro está a «progress» del
// centro al borde (0–1), tiene «band» de ancho (en la misma escala) y brilla más en el centro de ese
// ancho. «tint» lo tiñe por instancia (el aro de una mejora, del color de su rareza).
// Se mezcla (no se suma) con lo de detrás y lleva un contorno oscuro a los lados: así se ve también
// sobre la nieve.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.55, 0.2, 1.0);
uniform float intensity = 1.5;
// Pulsos por segundo (el aviso); 0 = fijo.
uniform float pulse_rate = 0.0;
// Contorno a los lados del aro: su color (con su opacidad) y su ancho (en la escala de «band»).
uniform vec4 outline_color : source_color = vec4(0.08, 0.03, 0.03, 0.45);
uniform float outline_width = 0.035;
instance uniform float progress = 1.0;
instance uniform float band = 0.1;
instance uniform float fade = 1.0;
instance uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	float d = length(UV - vec2(0.5)) * 2.0;
	float from_ring = abs(d - progress);
	float ring = 1.0 - smoothstep(0.0, band * 0.5, from_ring);
	float outline = 1.0 - smoothstep(band * 0.5, band * 0.5 + outline_width, from_ring);
	float pulse = pulse_rate > 0.0 ? 0.65 + 0.35 * sin(TIME * pulse_rate * TAU) : 1.0;
	ALBEDO = mix(outline_color.rgb, color.rgb * tint.rgb * intensity, ring);
	ALPHA = max(ring * color.a, outline * outline_color.a) * fade * pulse;
}
