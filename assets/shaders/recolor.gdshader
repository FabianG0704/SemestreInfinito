// Fase 8C: cambia el color de la ropa de un personaje (hoja de sprites).
// Solo toca los píxeles cuyo tono, saturación y brillo caen en los rangos
// dados (la ropa); el resto (piel, pelo, contorno) queda igual.
shader_type canvas_item;

uniform bool enabled = false;
uniform float target_hue = 0.0;      // 0..1
uniform vec2 hue_range = vec2(0.0, 1.0);  // 0..1; si x > y, el rango da la vuelta (rojos)
uniform vec2 sat_range = vec2(0.25, 1.0);
uniform vec2 val_range = vec2(0.1, 1.0);
uniform float min_sat_out = 0.45;    // ropa gris/negra: se le da algo de color; < 0 = gris (sin color)

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	if (enabled && COLOR.a > 0.5) {
		vec3 hsv = rgb2hsv(COLOR.rgb);
		bool in_hue = hue_range.x <= hue_range.y
				? (hsv.x >= hue_range.x && hsv.x <= hue_range.y)
				: (hsv.x >= hue_range.x || hsv.x <= hue_range.y);
		if (in_hue && hsv.y >= sat_range.x && hsv.y <= sat_range.y && hsv.z >= val_range.x && hsv.z <= val_range.y) {
			hsv.x = target_hue;
			hsv.y = min_sat_out < 0.0 ? 0.0 : max(hsv.y, min_sat_out);
			COLOR.rgb = hsv2rgb(hsv);
		}
	}
}
