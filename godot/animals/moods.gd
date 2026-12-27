class_name Moods
## What each mood does to the face. Left out means zero, or open eyes.
## lids: upper edge, lower edge, outward slant, bend; right_lids when the right eye does something else.
## shapes: blend shape weights.

const OPEN := Vector4(1.25, -1.25, 0.0, 0.0)
const SHUT := Vector4(-0.10, -0.10, 0.0, -0.30)

const ALL := {
	&"calm": {lids = Vector4(0.74, -1.25, 0.05, 0.16), shapes = {b_sad = 0.28}, wag = 0.15},
	&"happy": {lids = Vector4(1.0, -0.98, 0.0, 0.20), shapes = {jaw = 1.0, cheeks = 1.0, m_open = 1.0, b_up = 0.55}, open = 1.0, pupil = 1.12, wag = 1.0, perk = 0.5},
	&"focused": {lids = Vector4(0.52, -0.95, -0.34, 0.10), shapes = {m_frown = 0.45, b_angry = 1.0}, pupil = 0.92, perk = 0.35},
	&"hurt": {lids = Vector4(0.0, 0.0, 0.0, 0.0), shapes = {cheeks = 0.7, m_grit = 1.0, b_angry = 0.75}, teeth = 1.0, wince = 1.0, perk = -0.8},
	&"dizzy": {lids = OPEN, shapes = {jaw = 0.12, m_wave = 1.0, b_sad = 0.8, b_up = 0.5}, daze = 1.0, perk = -0.7},
	&"asleep": {lids = SHUT, shapes = {m_sleep = 1.0, b_sad = 0.35}, open = 0.6, perk = -0.9},
	&"scared": {lids = OPEN, shapes = {jaw = 0.55, m_oh = 1.0, b_sad = 0.9, b_up = 0.9}, open = 1.0, pupil = 0.55, shake = 1.0, perk = -0.6},
	&"smug": {lids = Vector4(0.30, -0.80, 0.0, 0.05), shapes = {cheeks = 0.5, m_smirk = 1.0, b_up = 0.35}, gaze = Vector2(0.75, 0.05), wag = 0.5, perk = 0.3},
	&"sad": {lids = Vector4(0.62, -1.0, 0.42, 0.12), shapes = {m_frown = 1.0, b_sad = 1.0}, gaze = Vector2(0.0, -0.45), pupil = 1.18, perk = -1.0},
	# The faces Motion wears underneath: while fighting, playing, swimming and waiting.
	&"joy": {lids = Vector4(1.05, -1.02, 0.0, 0.18), shapes = {jaw = 0.55, cheeks = 0.8, m_open = 0.8, b_up = 0.7}, open = 0.8, pupil = 1.12, wag = 0.6, perk = 0.5},
	&"bliss": {lids = Vector4(-0.12, -0.12, 0.0, 0.42), shapes = {cheeks = 1.0, m_smirk = 0.25, b_up = 0.35}, wag = 0.45, perk = 0.1},
	&"laugh": {lids = Vector4(-0.12, -0.12, 0.0, 0.42), shapes = {jaw = 1.0, cheeks = 1.0, m_open = 1.0, b_up = 0.5}, open = 1.0, wag = 0.8, perk = 0.2},
	&"roar": {lids = Vector4(0.56, -0.86, -0.42, 0.06), shapes = {jaw = 1.0, cheeks = 0.5, m_open = 1.0, b_angry = 1.0}, open = 1.0, pupil = 0.82, perk = 0.3},
	&"effort": {lids = Vector4(0.40, -0.60, -0.36, 0.06), shapes = {cheeks = 0.6, m_grit = 1.0, b_angry = 1.0}, teeth = 1.0, pupil = 0.88, perk = -0.3},
	&"angry": {lids = Vector4(0.46, -0.92, -0.46, 0.04), shapes = {m_frown = 0.9, b_angry = 1.0}, pupil = 0.88, perk = -0.2},
	&"wary": {lids = Vector4(0.44, -0.72, -0.12, 0.02), shapes = {m_frown = 0.4, b_angry = 0.5}, perk = 0.3},
	&"curious": {lids = Vector4(1.02, -1.10, 0.0, 0.14), right_lids = Vector4(0.80, -1.10, 0.0, 0.14), shapes = {b_up = 0.8}, pupil = 1.15, wag = 0.3, perk = 0.9},
	&"wish": {lids = Vector4(0.01, 0.01, 0.0, 0.27), shapes = {jaw = 0.21, m_oh = 1.0, cheeks = 1.0, b_up = 0.62}, open = 0.82, perk = -0.48},
	&"awe": {lids = OPEN, shapes = {jaw = 0.35, m_oh = 1.0, b_up = 1.0}, open = 0.9, pupil = 0.8, perk = 0.7},
	&"yawn": {lids = Vector4(-0.05, -0.05, 0.0, 0.10), shapes = {jaw = 1.0, m_oh = 1.0, b_up = 0.8}, open = 1.0, perk = -0.5},
	&"howl": {lids = Vector4(-0.08, -0.08, 0.0, -0.20), shapes = {jaw = 0.55, m_oh = 1.0, b_sad = 0.5, b_up = 0.8}, open = 1.0, perk = -0.7},
	&"wink": {lids = Vector4(0.62, -0.92, 0.0, 0.10), right_lids = Vector4(-0.12, -0.12, 0.0, 0.40), shapes = {cheeks = 0.8, m_smirk = 1.0, b_up = 0.5}, wag = 0.6, perk = 0.4},
	&"wince": {lids = Vector4(-0.05, -0.05, 0.0, 0.05), shapes = {cheeks = 0.8, m_wave = 0.6, b_angry = 0.4}, perk = -0.4},
	&"queasy": {lids = Vector4(0.34, -0.76, 0.28, 0.0), right_lids = Vector4(0.62, -0.92, 0.22, 0.0), shapes = {jaw = 0.1, m_wave = 1.0, b_sad = 0.9}, pupil = 0.8, perk = -0.7},
	&"flat": {lids = Vector4(0.16, -0.92, 0.0, 0.0), shapes = {m_frown = 0.35}, gaze = Vector2(0.7, 0.0), perk = -0.4},
}
