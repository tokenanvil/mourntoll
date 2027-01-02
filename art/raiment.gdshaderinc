#include "res://art/gilding.gdshaderinc"
uniform sampler2D weave : repeat_enable, filter_linear_mipmap;
uniform vec3 glow : source_color = vec3(1., 0.675, 0.45);
uniform float radiance = 0.0;
uniform float backlight = 0.0;
uniform float fill = 0.0;
uniform float flash = 0.0;
uniform float charred = 0.0;
instance uniform float black_salt = 0.0;
#ifdef GROUND_ITEM
const bool battle_worn = true;
#else
instance uniform bool battle_worn = false;
#endif
uniform bool weathered = false;
uniform bool foliage = false;
uniform vec4 livery : source_color = vec4(0.0);

varying vec3 local;
varying vec3 axis;

void vertex() {
	local = VERTEX;
	axis = NORMAL;
#ifdef CREATURE
	articulate(VERTEX, NORMAL, UV2.x);
#endif
}

float noise_at(vec3 p, vec3 weight) {
	return dot(weight, vec3(texture(weave, p.yz).r, texture(weave, p.zx).r, texture(weave, p.xy).r)) - 0.5;
}

void fragment() {
	vec3 weight = axis * axis;
	weight /= max(0.001, dot(weight, vec3(1.0)));
	float grain = noise_at(local * 3.7, weight);
	float stain = noise_at(local * 0.36, weight);
	float metal = UV.y;
	float cloth = smoothstep(0.75, 0.86, UV.x);
	vec3 dye = pow(COLOR.rgb, vec3(2.2));
	// Die Falten und Nähte der Blender-Modelle bleiben unter der Klassenfarbe sichtbar.
	float value = max(dye.r, max(dye.g, dye.b));
	dye = mix(dye, livery.rgb * (0.32 + value * 4.5), cloth * livery.a);
	// Die Rauheit unterscheidet in beiden Modellquellen Haut, Haar und Stoff.
	float skin = 1.0 - smoothstep(0.005, 0.024, abs(UV.x - 0.67));
	float eye = 1.0 - smoothstep(0.005, 0.024, abs(UV.x - 0.29));
	float brushed = noise_at(local * vec3(1.7, 12.0, 1.7), weight);
	float wear = (0.49 * grain + 0.37 * stain + 0.41 * metal * brushed)
			* (1.0 - 0.78 * skin - eye);
	float oxide = 0.0;
	if (battle_worn) {
		// In Vertiefungen sammelt sich Rost, an blanken Stellen bleiben Schleifspuren.
		float pits = noise_at(local * 0.98, weight) + 0.55 * grain + 0.42 * stain;
		oxide = metal * smoothstep(0.005, 0.18, pits);
		float scuffs = smoothstep(0.16, 0.27, brushed - pits * 0.46);
		vec3 rust = mix(vec3(0.094, 0.031, 0.014), vec3(0.43, 0.135, 0.039),
				smoothstep(-0.15, 0.18, grain));
		dye = mix(dye, rust, oxide);
		dye += vec3(0.27, 0.24, 0.19) * scuffs * metal;
		metal *= 1.0 - oxide * 0.91;
		// Scheuerstellen auf Leder und Tuch. Glas, Edelsteine und Glut bleiben farbig.
		float frayed = smoothstep(0.52, 0.76, UV.x);
		dye = mix(dye * (1.0 - 0.25 * frayed), vec3(0.38, 0.24, 0.13), frayed * scuffs);
		wear += grain * 0.64 + scuffs * 0.13;
	}
	if (weathered) {
		// In den Furchen bleiben Rost und getrockneter Lehm haften.
		float pits = noise_at(local * 1.17, weight) + 0.42 * grain;
		float dust = smoothstep(0.02, 0.26, pits + 0.36 * stain);
		dye *= mix(vec3(0.98, 0.94, 0.91), vec3(0.51, 0.29, 0.21), dust);
		wear += grain * 0.43 + pits * 0.45;
	}
	// Die Kruste wächst vom Korn der Oberfläche aus. Die Augen leuchten
	// weiterhin aus eigenen Einsätzen, der blanke Grat bleibt frei.
	float frost = grain * 0.58 + stain * 0.31 + brushed * 0.11;
	float crust = step(0.001, black_salt) * smoothstep(0.15, 0.21, frost + black_salt * 0.26);
	dye = mix(dye, vec3(0.009, 0.014, 0.019), crust * 0.93);
	wear += crust * grain;
	vec2 slope = clamp(vec2(dFdx(wear), dFdy(wear)), vec2(-0.09), vec2(0.09));
	NORMAL = normalize(NORMAL - vec3(slope, 0.0) * (0.34 + 0.17 * metal));
	float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float faded = smoothstep(-0.19, 0.24, stain);
	vec3 grime = mix(vec3(0.65, 0.59, 0.57), vec3(0.92, 0.95, 0.96), faded);
	grime = mix(grime, vec3(0.91, 0.88, 0.86), skin + eye);
	ALBEDO = dye * grime * max(0.3, 0.86 + wear - metal * 0.17);
	ROUGHNESS = clamp(UV.x + metal * 0.03 + oxide * 0.45 - wear * 0.42, 0.24, 1.0);
	METALLIC = metal;
	SPECULAR = 0.21 + metal * 0.24 + 0.065 * eye;
	// Warmes Streiflicht an Wangen und Ohren und kühle Kanten am Stahl.
	float sky = smoothstep(-0.65, 0.75, (mat3(INV_VIEW_MATRIX) * NORMAL).y);
	vec3 rim = metal * vec3(0.23, 0.31, 0.41) * (0.55 + 0.85 * sky) + cloth * dye * 0.24;
	// Der Treffer bleibt auch im Dunkeln lesbar, ohne die Modellierung zu überstrahlen.
	vec3 impact = glow * flash * (0.09 + 0.56 * dye + 0.62 * grazing);
	// Ein schmaler Lichtsaum betont auch die hellen Geweihspitzen und Flügeladern.
	rim += glow * backlight * (0.65 + dye);
	rim += crust * vec3(0.16, 0.23, 0.31) * (0.45 + metal);
	EMISSION = glow * (radiance + backlight * 0.28 * dye) + impact + grazing * (rim + skin * dye * vec3(0.28, 0.14, 0.09));
	vec3 reflected = ALBEDO * (0.24 + 0.92 * sky) + metal * (0.024 + 0.12 * sky);
	// Emaillierte Steine und die Glutfäden besitzen eigene Materialkennungen.
	float enamel = 1.0 - smoothstep(0.004, 0.012, abs(UV.x - 0.22));
	float ember = 1.0 - smoothstep(0.004, 0.012, abs(UV.x - 0.15));
	EMISSION += dye * (enamel * 0.16 + ember * 1.53);
	// Im blanken Stahl spiegelt sich der Himmel heller als in den Stofffalten.
	float steel = metal * smoothstep(0.16, 0.47, dye.b) * smoothstep(-0.06, 0.045, dye.b - dye.r);
	float blade = smoothstep(0.47, 0.69, dye.b);
	float highlight = 1.0 - smoothstep(0.0, 0.19, abs(NORMAL.x - 0.29 + brushed * 0.4));
	vec3 silver = vec3(0.44, 0.62, 0.88) * steel * (0.07 + 0.38 * sky + highlight * 0.61 + blade);
	EMISSION += (gilding(dye, metal, sky, wear) + silver) * (1.0 - crust) * (battle_worn ? 0.52 : 1.0);
#ifdef GROUND_ITEM
	// Siegel und Seltenheitskrone bleiben auch im Schatten erkennbar.
	EMISSION += dye * (0.43 + 0.19 * metal);
#endif
	EMISSION += (skin + cloth * smoothstep(0.35, 0.81, dye.g)) * dye * vec3(0.081, 0.12, 0.16) * sky;
	EMISSION += fill * reflected * vec3(0.73, 0.86, 1.0);
	if (foliage) {
		// Feuchte Spitzen und Blattkanten fangen das Licht über der dunklen Uferböschung.
		float sheen = smoothstep(0.084, 0.32, grain + 0.46 * stain + 0.16 * sky);
		EMISSION += vec3(0.84, 0.99, 1.08) * dye * (sheen * 0.61 + grazing * 0.46);
	}
	ALBEDO *= 1.0 - 0.91 * charred;
	EMISSION *= 1.0 - 0.94 * charred;
#ifdef FADE_OUT
	if (faded_pixel(FRAGCOORD.xy)) {
		discard;
	}
#endif
}
