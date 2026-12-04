shader_type spatial;
// Hierba del Brosque: el verde de siempre, pero con manchas grandes más claras y más oscuras, calvas
// de hierba seca, algún tramo de sendero de tierra pisada y un grano fino, todo por la posición en el
// mundo (sin costuras), y pintado por cuadraditos, como una textura pixelada de PS1. Sin texturas:
// ruido de valores en el propio shader.

uniform vec3 base_color : source_color = vec3(0.36, 0.6, 0.28);
uniform vec3 dark_color : source_color = vec3(0.24, 0.47, 0.22);
uniform vec3 light_color : source_color = vec3(0.47, 0.68, 0.3);
uniform vec3 dry_color : source_color = vec3(0.68, 0.64, 0.32);
// Tamaño de las manchas grandes y de las calvas secas (metros por celda de ruido).
uniform float patch_size = 14.0;
uniform float dry_size = 23.0;
// Cuánta parte del suelo es hierba seca (0 = nada).
uniform float dry_amount = 0.3;
// Grano fino: tamaño (m) y cuánto se nota.
uniform float grain_size = 1.3;
uniform float grain_strength = 0.06;
// Textura pixelada, como en la PS1: el suelo se pinta por cuadraditos de texel_size metros (0: liso),
// cada uno con su propio tono (cuánto varía: texel_strength).
uniform float texel_size = 0.14;
uniform float texel_strength = 0.07;
uniform float roughness_value = 0.95;
// Senderos de tierra pisada: siguen las curvas de nivel de un ruido (path_size: metros por celda) y
// solo se ven a tramos (path_segment_size; path_amount: qué parte del suelo los tiene, 0 = ninguno).
// Su ancho, en unidades del ruido, y cuánto se difumina el borde; el borde se rompe con el grano.
uniform vec3 path_color : source_color = vec3(0.52, 0.4, 0.26);
uniform float path_size = 32.0;
uniform float path_width = 0.02;
uniform float path_softness = 0.014;
uniform float path_segment_size = 40.0;
uniform float path_amount = 0.3;
uniform float path_ragged = 0.012;

varying vec2 world_xz;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

// Dos octavas: manchas con borde irregular.
float patches(vec2 p) {
	return value_noise(p) * 0.7 + value_noise(p * 2.7 + vec2(17.0, 5.0)) * 0.3;
}

// Cuánto sendero hay en [p] (0–1): cerca de la curva media del ruido, en los tramos que se ven, con el
// borde roto por [ragged] (el grano, de −0,5 a 0,5).
float trail(vec2 p, float ragged) {
	if (path_amount <= 0.0) {
		return 0.0;
	}
	float level = patches(p / path_size + vec2(-23.0, 61.0));
	float distance_to_line = abs(level - 0.5) + ragged * path_ragged;
	float line = 1.0 - smoothstep(path_width, path_width + path_softness, distance_to_line);
	float segment = value_noise(p / path_segment_size + vec2(13.0, -7.0));
	float shown = smoothstep(1.0 - path_amount, 1.0 - path_amount + 0.1, segment);
	return line * shown;
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 texel = texel_size > 0.0 ? floor(world_xz / texel_size) : vec2(0.0);
	vec2 xz = texel_size > 0.0 ? (texel + 0.5) * texel_size : world_xz;
	float shade = patches(xz / patch_size);
	vec3 color = mix(dark_color, light_color, smoothstep(0.25, 0.75, shade));
	color = mix(base_color, color, 0.75);
	float dry = smoothstep(1.0 - dry_amount, 1.0 - dry_amount + 0.12, patches(xz / dry_size + vec2(40.0, 9.0)));
	color = mix(color, dry_color, dry * 0.7);
	float grain = value_noise(xz / grain_size) - 0.5;
	color = mix(color, path_color, trail(xz, grain));
	color *= 1.0 + grain * grain_strength * 2.0;
	if (texel_size > 0.0) {
		color *= 1.0 + (hash(texel) - 0.5) * texel_strength * 2.0;
	}
	ALBEDO = color;
	ROUGHNESS = roughness_value;
}
