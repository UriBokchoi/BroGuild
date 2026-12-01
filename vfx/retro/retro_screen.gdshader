shader_type spatial;
// El mundo 3D como en la PS1: un rectángulo que cubre la pantalla (delante de todo, sin luz ni
// niebla) y pinta cada bloque de pixel_size × pixel_size con el color de su centro. Se salta los
// píxeles marcados con 1 en el stencil: lo nítido (personajes, enemigos, recogibles y proyectiles;
// ver RetroMaterials.STENCIL_MARK). Va el primero de lo transparente (prioridad mínima): partículas,
// números de daño y demás transparencias se dibujan después, nítidas.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 1;

uniform sampler2D screen : hint_screen_texture, filter_nearest;
// Lado de cada píxel grande, en píxeles de la pantalla.
uniform float pixel_size = 1.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 cell = floor(FRAGCOORD.xy / pixel_size);
	ALBEDO = textureLod(screen, (cell + 0.5) * pixel_size / VIEWPORT_SIZE, 0.0).rgb;
}
