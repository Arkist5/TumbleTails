extends RefCounted
## The short rules on the right-hand page. Each line is paired with an
## actual button (for the last device used), or a small pictogram.

const Lesson = preload("res://front/practice/lesson.gd")

const TABS := [["Controls","pad"],["Moves","bonk"],["Games","crown"],["Adventure","compass"],["Extras","trophy"]]
enum Tab { CONTROLS, MOVES, GAMES, TRIP, EXTRAS }

const CONTROLS := [
	["Move", &"stick", "Aim with the same stick or keys."],
	["Run", &"run", "Hold while moving."],
	["Jump", &"jump", "Climb back up from a ledge."],
	["Punch", &"punch", "Tap twice for a one-two."],
	["Haymaker", &"hold_punch", "Let go at the sparkle."],
	["Kick", &"kick", "Run or jump first for a dropkick."],
	["Headbutt", &"headbutt", "Run first for a roll."],
	["Grab", &"grab", "Hold on and punch to throw."],
	["Block", &"guard", "Time it right for a parry."],
	["Turn camera", &"look", "When the camera follows you."],
	["Emotes", &"emotes", "Wave, dance, laugh or nap."],
	["Pause", &"pause", "Check the rules mid-match."],
]

const TECHNIQUES := [
	["bonk","Hit them with the other paw","Stay close. Tap again just as the first punch lands.","The second hit has to connect."],
	["star","Wait for the sparkle","Keep holding through the first jab. Let go when your paw flashes gold.","Give yourself room to swing."],
	["fly","Kick at a sprint","Hold run and move towards Mochi. Kick before you bump into her.","You can also dropkick from a jump."],
	["hug","Lift with both paws","Hold grab until Mochi is overhead. Keep holding as you punch.","Aim with your movement. Try a backwards throw."],
	["shield","Slip out of a grab","Let Mochi catch you. Tap block as you start to rise.","A held block won’t work. Wait for the lift."],
	["time","Send the punch back","Stand still. Tap block as the paw swings towards you.","Too early? You’ll block the hit and miss the parry."],
]

# [mode, art, objective, three instructions, bottom line].
const GAMES := [
	[&"stand",&"top_dog","Be the last animal or team still standing.",[
		[&"punch","Knock a rival out, then move in."],
		[&"grab","Carry them to the edge. Punch to throw."],
		[&"jump","If you catch the ledge, jump to climb back."],
	],"Pick Grand Tour to change arenas every round."],
	[&"crown",&"crowned","Wear the crown for 20 seconds in all.",[
		[&"stick","Run through the crown to put it on."],
		[&"hold_punch","A knockout sends the crown flying."],
		["icon:time","Your seconds stay on the clock if you lose it."],
	],"Even if you fall off, you get another shot."],
	[&"tick",&"tick_tock","Stay alive. The carrier goes out when the fuse burns down.",[
		[&"grab","Got a bomb? Grab another animal to pass it."],
		[&"punch","A hit works too. They can’t give it straight back."],
		[&"run","Get away from the blast. Mind the second bomb!"],
	],"Six animals or more can mean two live bombs."],
	[&"ball",&"paw_ball","Get the ball into the other team’s goal.",[
		[&"kick","Face the goal and kick through the ball."],
		[&"headbutt","Knock it clear before it crosses your line."],
		[&"grab","Move their keeper out of your teammate’s way."],
	],"One of you can hang back and cover your own goal."],
	[&"castle",&"castle_deliver","Carry their hamster king back to your crown cushion.",[
		[&"grab","Steal their king. Two carriers move him faster."],
		[&"punch","Aim at a friend and pass. Hold grab to catch."],
		[&"guard","Brace in a flood or block a well-fed king’s burp."],
	],"In overtime, score or hold their king for 12 seconds in all."],
	[&"boss",&"boss_down","Beat Grumblegear together before you run out of hearts.",[
		["icon:eye","Watch the gloves. Let the big swing miss."],
		[&"punch","Rush in and hit the glowing parts."],
		[&"run","Get clear. Watch his key and his nose."],
	],"You’re all on the same side, even the bots."],
	[&"party",&"party_win","Same animals. Five games. Most stars wins.",[
		["icon:crown","Start with crown, bomb and ball in any order."],
		["icon:boss","Team up for Boss Bash. A win helps everybody."],
		["icon:star","Last One Standing pays double stars."],
	],"A win in the finale is worth six stars."],
]

const TRIP := [
	[[&"punch","Hit both bells on the roof to open the case."],
	 [&"grab","Carry the cake back to the van. Hang on tight!"],
	 ["icon:heart","Look for heart biscuits on the way."]],
	[[&"grab","Get the guards over the side before the roofs fall."],
	 [&"jump","Cross the gaps. Watch the swinging signals."],
	 [&"punch","Hit the engine bell to finish the job."]],
	[[&"guard","Stand at a leak and hold block to patch the hull."],
	 [&"punch","Hit a lit cannon to stop the next shot."],
	 ["icon:ship","Survive three broadsides. Every plank counts."]],
	[[&"punch","Hit the red switch on a press to light a lamp."],
	 [&"run","Leave the circle before the stamp comes down."],
	 ["icon:claw","Keep moving. A claw can pick you up."]],
	[[&"jump","Jump the rings. Keep an eye on the floor."],
	 [&"punch","Strike the heart when the crown opens."],
	 [&"guard","Parry a falling star to send it back."]],
	[["icon:gift","Walk into a snowball to roll it bigger."],
	 [&"punch","Launch it at Flurry. A giant one makes him dizzy."],
	 [&"guard","Dig your claws in when he tips the globe."]],
]

const EXTRAS := [
	["Two players","pad",&"dream_team","Join in","Choose Play or Adventure and pick an animal each.",[
		["icon:pad","Join at animal selection with A on a second controller."],
		["icon:keys","Share one keyboard. Press Space on the left or I on the right."],
		[&"more","Open your closet before you’re ready."],
	],"In Play, open Options to set the sides, bots, skill and more."],
	["Camera","eye",&"world_tour","Keep your bearings","Follow your own animal or share the whole arena.",[
		[&"more","Change camera on the map or match setup."],
		[&"look","In follow view, turn and look around corners."],
		[&"view","In a fight, open the camera dials. Press again to save."],
	],"Press the right stick to look where your animal is facing."],
	["Dodges & edges","fly",&"not_today","Stay in the fight","Save a little stamina for the edge.",[
		[&"headbutt","Run and headbutt to roll on the ground."],
		[&"guard","In the air, move and tap block to dodge once."],
		[&"grab","Reach for a ledge. Jump once you’ve caught it."],
	],"Try these moves with a friend in free sparring."],
	["Toys","gift",&"toy_box","Use what falls","Keep an eye out for the little parachutes.",[
		[&"grab","Take a toy. Let go of grab once it’s yours."],
		[&"punch","Use the toy. Some work best if you hold on."],
		[&"grab","Hold grab again and punch to throw it."],
	],"Try the rubber chicken. All five slaps earn a sticker."],
	["Clouds","fish",&"sky_duck","Out of the round?","Steer the target from your cloud and make trouble.",[
		[&"punch","Throw a fish. A rival can punch it right back."],
		[&"grab","Drop a peel under someone’s feet."],
		[&"headbutt","Throw a bomb. Give it a little room."],
	],"Land three hits, then press jump for a surprise."],
	["Castle tricks","cake",&"castle_air","Storm the castle","Feed your king cake to make him harder to carry.",[
		[&"punch","Break a cake wall or hit your rolling pin."],
		[&"punch","Fire your cream cannon from up close."],
		["icon:fly","Aim from the catapult mat for a flying entrance."],
	],"The tunnel stays dry when the chocolate rises."],
	["Highlights","play",&"sky_bowl","Save a highlight","After a game, watch up to four of the best moments.",[
		[&"more","Open Highlights from the results. Press again to replay."],
		[&"ok","Pause the action. Use left and right to change clips."],
		[&"alt","Save the clip. Press again to open its folder."],
	],"Look in Movies or Videos under Tumble Tails."],
	["Trophies","trophy",&"legend","Settle the score","The trophy room tracks the whole household.",[
		["icon:trophy","Pick a trophy to see how to earn it."],
		[&"ok","Give the trophy a spin."],
		[&"more","Flip to Rivalry to see who’s ahead."],
	],"Rivalry follows your player number, even if you change animals."],
	["Party photos","heart",&"party_five","One for the album","Open Party Photos from the chapter map after the finale.",[
		[&"view","Start a photo session. Press again to open the folder."],
		[&"alt","Each player can pick a pose. Change frames with left or right."],
		[&"ok","Save your picture. Press back to return to the map."],
	],"Look in Pictures under Tumble Tails."],
]

static func topic_count(tab: int, passport: Passport) -> int:
	match tab:
		Tab.MOVES: return Lesson.LIST.size()
		Tab.GAMES: return GAMES.size()
		Tab.TRIP: return Trail.STOPS.size()+1
		Tab.EXTRAS: return EXTRAS.size() if passport and passport.cleared(Trail.PARTY) else EXTRAS.size()-1
	return 0


static func index_entry(tab: int, item: int, passport: Passport) -> Array:
	match tab:
		Tab.MOVES:
			return [Lesson.LIST[item].title,TECHNIQUES[item][0] if item<TECHNIQUES.size() else "pad"]
		Tab.GAMES:
			var data := Modes.named(GAMES[item][0])
			return [data.title,data.icon]
		Tab.TRIP:
			if item == 0: return ["Your journey","compass"]
			var available := passport and passport.unlocked(item-1)
			var icon: String = ["cake","train","ship","press","crown","gift"][item-1] if available else "lock"
			return ["%d   %s"%[item,Trail.STOPS[item-1].short],icon]
		Tab.EXTRAS:
			return [EXTRAS[item][0],EXTRAS[item][1]]
	return []


static func entry(tab: int, item: int, passport: Passport) -> Array:
	match tab:
		Tab.MOVES:
			return ["Free sparring",&"dream_team","Throw a few punches in the practice ring.",[
				[&"ok","Start with Mochi. A second device can join at any time."],
				[&"prev","Put both animals back in their corners."],
				[&"pause","Return to the list and choose a new lesson."],
			],"No scores or trophies. The six practice patches last until you quit."]
		Tab.GAMES:
			var game: Array = GAMES[item]
			return [Modes.named(game[0]).title,game[1],game[2],game[3],game[4]]
		Tab.TRIP:
			return _chapter(item-1,passport)
		Tab.EXTRAS:
			var note: Array = EXTRAS[item]
			return [note[3],note[2],note[4],note[5],note[6]]
	return []


static func _chapter(chapter: int, passport: Passport) -> Array:
	if chapter<0:
		return ["The birthday trail",&"castle_cake","Track down a missing birthday cake, solo or together.",[
			["icon:compass","Clear a chapter to unlock the next stop and an outfit."],
			[&"guard","Hold block beside a fallen friend to help them up."],
			[&"alt","Switch to Hard on the map after your first win there."],
		],"Every win adds your new stars. Collect them all at your own pace."]
	var stop: Dictionary = Trail.STOPS[chapter]
	if not passport or not passport.unlocked(chapter):
		return [stop.title,&"lock",stop.get("teaser","The birthday trail starts here."),[
			["icon:compass","Finish %s to open this stop."%Trail.STOPS[chapter-1].title],
			["icon:book","Come back for tips once you get there."],
			["icon:star","Find three new stars when the chapter opens."],
		],"The chapter map keeps your progress."]
	var foot := "Win for the %s outfit."%stop.reward
	if passport.cleared(chapter):
		foot = "Hard   •   "+stop.hard_tip
	return [stop.title,stop.id,stop.job,TRIP[chapter],foot]


static func stars(chapter: int, passport: Passport) -> Array:
	var stamp: Dictionary = passport.pages[chapter]
	var stop: Dictionary = Trail.STOPS[chapter]
	var rows := []
	for i in 3:
		rows.append(["won" if int(stamp.stars)&(1<<i) else "open",stop.stars[i]])
	var total := Trail.stars(stamp.stars)
	var status := "Hard cleared" if stamp.rank==2 else "Normal cleared" if stamp.rank==1 else "First trip"
	var title := "%d of 3 stars collected   •   %s"%[total,status]
	return [stop.title,stop.id,title,rows,"Stars are yours after a win. You can earn them on different trips."]
