class_name Icons
## Small line icons, drawn from SVG at the size asked for and kept.

const PATHS := {
	press = '<path d="M3 3h18M10 4v6h4V4M5 10h14l2 4H3zM4 21h16M12 15v5m-3-3 3 3 3-3"/>',
	claw = '<path d="M12 2v4M8 7l-5 6 4 8 2-4m7-10 5 6-4 8-2-4M12 10v5"/><circle cx="12" cy="8" r="3"/>',
	ship = '<path d="M4 14h17l-4 5H7zM12 3v11M10 5l-5 6h5zM14 5l5 6h-5zM2 21q3-2 5 0 2 2 5 0 2-2 5 0 2 2 5 0"/>',
	patch = '<path d="M9 4h6v5h5v6h-5v5H9v-5H4V9h5z"/>',
	gun = '<path d="M4 14 17 5l3 5-8 5M15 6l5 7M8 21H3M14 18l6 3"/><circle cx="10" cy="17" r="4"/>',
	fin = '<path d="M4 17Q4 10 16 4q-2 9 4 13M2 18q3-2 5 0 2 2 5 0 2-2 5 0 2 2 5 0"/>',
	cake = '<path d="M4 21v-8q0-3 3-3h10q3 0 3 3v8ZM2 21h20M4 14q2 4 5 0 3 4 6 0 3 4 5 0M12 10V7"/><path stroke="none" fill="#C" d="M12 0q5 7 0 7-5 0 0-7Z"/>',
	van = '<path d="M3 17H2V5h12v12H8m6-9h4l4 5v4h-1m-8 0h3m-1-4h6"/><circle cx="5.5" cy="18" r="2.5"/><circle cx="18.5" cy="18" r="2.5"/><path fill="#C" stroke="none" d="m8 8 1-1c4-.6 3 3-1 6-4-3-5-6.6-1-6Z"/>',
	heart = '<path d="M12 21Q2 14 2 8q0-5 5-5 3 0 5 4 2-4 5-4 5 0 5 5 0 6-10 13Z" fill="#C"/>',
	compass = '<circle cx="12" cy="12" r="10"/><path fill="#C" stroke-width="1.2" d="m18 6-3.7 8.3L6 18l3.7-8.3Z"/><circle cx="12" cy="12" r="1.6" stroke="none" fill="#fffbee"/>',
	time = '<circle cx="12" cy="13.5" r="8.5"/><path d="M12 9v5l3 1.5M9 2h6M12 2v3M18 7l2-2"/>',
	hard = '<path fill="#C" stroke="none" d="M13 1q0 5-4 8Q6 7 6 5 0 12 4 18q2 4 8 4 9-.4 9-9-1-7-8-12Z"/><path fill="#fffbee" stroke="none" d="m12 10-3.5 5q-1.5 5 3.5 5 6 0 3.5-5Z"/>',
	trophy = '<path d="M6 4H2v3q0 6 7 6M18 4h4v3q0 6-7 6M12 15v4M8 21h8"/><path fill="#C" stroke-width="1.7" d="M6 2h12v5q0 8-6 8T6 7Z"/><path fill="#fffbee" stroke="none" d="m12 4 1.1 2.6 2.7.3-2.1 1.9.6 2.7L12 10l-2.3 1.5.6-2.7-2.1-1.9 2.7-.3Z"/>',
	lock = '<rect x="4" y="11" width="16" height="11" rx="3" fill="#C" stroke-width="1.3"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/><path stroke="#fffbee" d="M12 15v3"/>',
	play = '<path fill="#C" stroke="none" d="M5 4Q5 1 8 2.5L22 10.3Q24.5 12 22 13.7L8 21.5Q5 23 5 20Z"/>',
	gear = '<circle cx="12" cy="12" r="3.4"/><path d="M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1M16.6 16.6l2.1 2.1M5.3 18.7l2.1-2.1M16.6 7.4l2.1-2.1"/>',
	pad = '<path d="M7 5h10q4 0 5 10c.6 5-2 6-5.2 2L15 15H9l-1.8 2C4 21 1.4 20 2 15Q3 5 7 5Z"/><path d="M6 10h4M8 8v4m7-1h.1m2.3-2.1h.1"/>',
	keys = '<rect x="2" y="6" width="20" height="13" rx="3"/><path d="M6 10h.1m3.9 0h.1m3.9 0h.1m3.9 0h.1M7 15h10"/>',
	back = '<path d="m10 5-7 7 7 7M4 12h17"/>',
	again = '<path d="M20 12a8 8 0 1 1-2.4-5.7M20 3v5h-5"/>',
	home = '<path d="M3 11.5 12 4l9 7.5M6 10v10h12V10"/>',
	paw = '<g fill="#C" stroke="none"><ellipse cx="6" cy="10" rx="2.2" ry="3"/><ellipse cx="10" cy="6" rx="2.2" ry="3.1"/><ellipse cx="15" cy="6" rx="2.2" ry="3.1"/><ellipse cx="19" cy="10" rx="2.2" ry="3"/><path d="M12.500 11q5 3 5 6.500 0 3-2.500 2.700-2.500-.8-5 0Q7.500 20.500 7.500 17.500q0-3.500 5-6.500Z"/></g>',
	left = '<path stroke-width="4" d="m15 5-7 7 7 7"/>',
	right = '<path stroke-width="4" d="m9 5 7 7-7 7"/>',
	close = '<path d="m6 6 12 12m0-12L6 18"/>',
	robot = '<rect x="3" y="7" width="18" height="14" rx="5"/><path d="M12 3v4M9 12v2m6-2v2m-5 3h4"/>',
	star = '<path fill="#C" d="m12 2.500 2.900 6.200 6.600.8-4.900 4.600 1.300 6.700L12 17.500l-5.900 3.300 1.300-6.700L2.500 9.500l6.600-.8Z"/>',
	ring = '<circle cx="12" cy="12" r="8.500"/><path d="M12 12l7-7m-4 0h4v4"/>',
	bonk = '<path fill="#C" d="m12 2 2.600 6.400L21 9l-5 4.300L17.600 20 12 16.600 6.400 20 8 13.300 3 9l6.400-.6Z"/>',
	eye = '<path d="M1.500 12Q12 0 22.500 12 12 24 1.500 12Z"/><circle fill="#C" cx="12" cy="12" r="3.400"/>',
	ticket = '<path d="M3 5h18v4a3 3 0 0 0 0 6v4H3v-4a3 3 0 0 0 0-6ZM15 7v1m0 3v2m0 3v1"/>',
	train = '<path d="M5 14V6q0-3 7-3t7 3v8a3 3 0 0 1-3 3H8a3 3 0 0 1-3-3ZM5 10h14M12 4v5M8 13.5h.1m7.8 0h.1M9 17l-4 4m10-4 4 4M7 20h10"/>',
	bell = '<path d="M5 17q2-2 2-7a5 5 0 0 1 10 0q0 5 2 7ZM10 20q2 2 4 0M12 3v2"/>',
	shield = '<path d="M12 3q4 2.500 8 2.500 0 11-8 15.500Q4 16.500 4 5.500 8 5.500 12 3Z"/>',
	hug = '<path d="M6 12q0-6 6-6t6 6M3 13q3 7 9 7t9-7"/><circle cx="12" cy="11.500" r="2.400"/>',
	fly = '<path d="M2 16q8-2 12-9l3 1-2 4 6 1-1 2-7 1q-5 3-11 0Z"/>',
	nap = '<path d="M4 6h6l-6 7h6M14 4h5l-5 6h5"/><path d="M5 19q7-3 14 0"/>',
	hop = '<path d="M4 20h16M8 16q4-14 8 0"/><path d="m11 4 1-2 1 2"/>',
	sound = '<path fill="#C" d="M3 9h4l5-5v16l-5-5H3z"/><path d="M16 9q3 3 0 6m3-9q6 6 0 12"/>',
	screen = '<rect x="2.500" y="4" width="19" height="13" rx="2.500"/><path d="M8 21h8m-4-4v4"/>',
	power = '<path d="M12 3v8M7 6.500a8 8 0 1 0 10 0"/>',
	help = '<circle cx="12" cy="12" r="10"/><path d="M8.700 9a3.380 3.380 0 1 1 5 2.900q-1.700.9-1.700 2.200M12 17.500h.01"/>',
	crown = '<path fill="#C" d="M3.500 8.500 8 12l4-7 4 7 4.500-3.500L19 19H5Z"/>',
	bomb = '<circle fill="#C" cx="10.500" cy="14.500" r="7"/><path d="m15.500 9.500 2.500-2.500q2-2 3.500-.5M20 2.500v.1M22.500 9v.1"/>',
	fish = '<path fill="#C" d="M2.500 12.500Q7 6 13 7.500q3 .8 5 3.500l4-4q-1 5.500 0 10.500l-4-3.500q-2 3-5.500 3.700Q6.500 18.500 2.500 12.500Z"/><path stroke="#192d57" stroke-width="2.200" d="M7.500 11.500h.1"/><path fill="#C" d="m9.500 7.500 3.500-3.500 2.500 4"/>',
	duck = '<path fill="#C" d="M2.500 12q3 2 6.500.5Q7.500 3 14 3q5 0 5 5 0 1.500-.8 2.700Q21.500 13 20.500 16.500 19 21 12 21 3.500 21 2.500 12Z"/><path stroke="#192d57" stroke-width="2.200" d="M14.700 7.300h.1"/><path fill="#C" d="m19.300 6.500 3.700 1.200-3.700 2"/>',
	peel = '<path fill="#C" stroke-width="1.400" d="M10.700 2h2.600l.6 5.500q6 2.200 8.600 11.500-2.600-1.700-5.200-1.600-.8-3.200-2.700-5.200.6 5.300-1.200 10.300l-1.400-1.400-1.400 1.400q-1.800-5-1.200-10.300-1.900 2-2.700 5.200-2.600-.1-5.200 1.600 2.600-9.300 8.600-11.500Z"/>',
	ball = '<circle cx="12" cy="12" r="9.500"/><path fill="#C" d="m12 7.500 4.300 3.100-1.600 5.100H9.300l-1.600-5.100Z"/><path d="M12 7.500v-5M16.300 10.600l4.900-1.600M14.700 15.700l3 4.200M9.300 15.700l-3 4.200M7.700 10.600 2.800 9"/>',
	boss = '<path fill="#C" d="M4 21V9q0-6 8-6t8 6v12l-4-2.500-4 2.500-4-2.500Z"/><path stroke="#fffbee" d="m7.500 8.500 3 1.500m6-1.500-3 1.500M9 14.500h6"/>',
	hat = '<path d="M2.500 18.500h19M6 18q0-13 6-13t6 13M6.500 13.500h11"/>',
	face = '<circle cx="7" cy="9" r="4.300"/><circle cx="17" cy="9" r="4.300"/><path d="M11.300 8.500q.7-.6 1.400 0M4 19q8 4 16 0"/>',
	cape = '<path fill="#C" d="M8 3.500q4 2.500 8 0l4.500 15.500q-2.200 2.600-4.200.2-2 2.600-4.300.2-2.300 2.400-4.300-.2-2 2.400-4.200-.2Z"/>',
	gift = '<path d="M4 11h16v10H4ZM2.500 7h19v4h-19ZM12 7v14M12 7Q6 7 6.500 4T12 7q5-6 5.500-3T12 7"/>',
	check = '<path stroke-width="4" d="m5 12.500 5 5 9.500-11"/>',
	book = '<path d="M12 6Q8 3 2.500 4v15Q8 18 12 21q4-3 9.500-2V4Q16 3 12 6Zm0 0v15"/><path fill="#C" d="m17 8 .9 1.900 2 .3-1.400 1.400.3 2-1.800-1-1.800 1 .3-2-1.400-1.400 2-.3Z" stroke-width="1"/>',
	plug = '<path d="M9 3v5m6-5v5M6 8h12v3a6 6 0 0 1-12 0ZM12 17v4"/>',
}

static var _made: Dictionary[String, Texture2D] = {}


static func get_icon(name: String, colour := Look.INK, size := 96) -> Texture2D:
	var key := "%s %s %d" % [name, colour.to_html(false), size]
	if not _made.has(key):
		var hex := "#" + colour.to_html(false)
		_made[key] = from_svg('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="%s" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round">%s</svg>' % [hex, PATHS[name].replace("#C", hex).replace("#fffbee", "#fffbee" if colour.get_luminance() < 0.7 else "#" + Look.INK.to_html(false))], size / 24.0)
	return _made[key]


static func from_svg(text: String, scale: float) -> Texture2D:
	var image := Image.new()
	if image.load_svg_from_string(text, scale) != OK:
		push_error("bad icon")
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
