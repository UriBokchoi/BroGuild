shader_type canvas_item;
// El mundo 3D como en la PS1: píxeles grandes (cada bloque de pixel_size × pixel_size toma el color
// de su centro), menos tonos por color y un tramado ordenado (Bayer 4 × 4) entre tono y tono. Va en
// una capa por debajo de la interfaz, que sigue nítida.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
// Lado de cada píxel grande, en píxeles de la pantalla.
uniform float pixel_size = 1.0;
// Tonos por canal (32: 15 bits, como la PS1).
uniform float color_levels = 256.0;
// Cuánto se nota el tramado (1: un tono entero).
uniform float dither = 0.0;

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / pixel_size);
	vec2 uv = (cell + 0.5) * pixel_size * SCREEN_PIXEL_SIZE;
	vec3 color = textureLod(screen, uv, 0.0).rgb;
	int index = int(mod(cell.x, 4.0)) + int(mod(cell.y, 4.0)) * 4;
	float steps = color_levels - 1.0;
	color += (BAYER[index] / 16.0 - 0.5) * dither / steps;
	color = floor(clamp(color, 0.0, 1.0) * steps + 0.5) / steps;
	COLOR = vec4(color, 1.0);
}
