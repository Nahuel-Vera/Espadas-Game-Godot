shader_type canvas_item;

uniform vec4 color_borde : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float grosor : hint_range(0.0, 50.0) = 100.0;

void vertex() {
	VERTEX += (UV * 2.0 - 1.0) * grosor;
}

bool dentro_de_textura(vec2 uv) {
	return uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0;
}

vec4 muestrear(sampler2D tex, vec2 uv) {
	return dentro_de_textura(uv) ? texture(tex, uv) : vec4(0.0);
}

void fragment() {
	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 nuevo_tamano = tex_size + vec2(grosor * 2.0);
	vec2 uv = (UV * nuevo_tamano - vec2(grosor)) / tex_size;

	vec4 sprite_color = muestrear(TEXTURE, uv);
	vec2 size = TEXTURE_PIXEL_SIZE * grosor;

	float alpha = sprite_color.a;
	alpha += muestrear(TEXTURE, uv + vec2(0.0, -size.y)).a;
	alpha += muestrear(TEXTURE, uv + vec2(0.0, size.y)).a;
	alpha += muestrear(TEXTURE, uv + vec2(-size.x, 0.0)).a;
	alpha += muestrear(TEXTURE, uv + vec2(size.x, 0.0)).a;

	vec4 final_color = mix(color_borde, sprite_color, sprite_color.a);
	COLOR = vec4(final_color.rgb, clamp(alpha, 0.0, 1.0));
}
