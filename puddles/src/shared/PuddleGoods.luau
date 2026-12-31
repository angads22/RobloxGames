-- Fish, umbrellas and rewards. Your screen shows them, the server keeps count with them, so both read this one list.
local rgb = Color3.fromRGB
local G = {}
G.ISLAND, G.WORLD, G.BELL, G.GIFT = 10, 20, 25, 100 -- coins for finding an island / another world / ringing the bell / from Plop in the tutorial (enough for the Reef Umbrella and the first Big Lungs), also if you skip it
G.DRIFT = {Bottle = 5, Duck = 8, Crate = 10, Barrel = 12, Chest = 40} -- what floats at sea (PuddleSea) and what you get for it
G.WHALE = 25 -- for meeting the whale the first time
G.MOVES = {"Wave", "Cheer", "Dance", "Robot", "Flip", "Twirl", "Sit", "Nap", "Flop"} -- the wheel, in this order (PuddleMoves). The others only get to see what's in here
G.BOOK = {{5, 40}, {10, 100}, {20, 300}, {28, 1000}} -- the fish book: with that many kinds in it you get that many coins, once. The last number is all of them

-- key = the name it's saved under: never change that one, or people lose their umbrella
-- New ones go at the end: their models are LowPolyKit.Open4, Closed4 and so on in this order (ServerStorage.WorldBrollies builds them). The shop sorts them by price
G.UMBRELLAS = { -- rows: what it's good at, raindrops out of 5, the real number. paint: the colours of its shop window. fx: it glows, it sparkles. face: it has one, and it looks where you look
	{key = "Old", name = "Old Umbrella", price = 0, reach = 45, pull = 1, air = 1, rows = {{"Reach", 1, "45"}, {"Pull", 1, "x1"}, {"Air", 1, "40 s"}}, paint = {rgb(222, 74, 70), rgb(250, 246, 238)}, about = "Found it on the beach. It mostly works."},
	{key = "Reef", name = "Reef Umbrella", price = 60, reach = 60, pull = 1.25, air = 1.25, rows = {{"Reach", 2, "60"}, {"Pull", 2, "x1.25"}, {"Air", 2, "50 s"}}, paint = {rgb(42, 146, 158), rgb(252, 234, 192)}, about = "Holds a little extra air on the way down."},
	{key = "Storm", name = "Storm Umbrella", price = 200, reach = 75, pull = 1.6, air = 1.5, rows = {{"Reach", 3, "75"}, {"Pull", 3, "x1.6"}, {"Air", 3, "60 s"}}, paint = {rgb(126, 88, 200), rgb(206, 184, 246)}, about = "Stitched for the biggest thing down there."},
	{key = "Leaf", name = "Leaf Umbrella", price = 90, reach = 50, pull = 1.1, air = 1.75, rows = {{"Reach", 1, "50"}, {"Pull", 1, "x1.1"}, {"Air", 3, "70 s"}}, paint = {rgb(74, 150, 66), rgb(222, 240, 196)}, about = "Fell off a very big plant. It breathes for you."},
	{key = "Melon", name = "Melon Umbrella", price = 120, reach = 60, pull = 1.5, air = 1.25, rows = {{"Reach", 2, "60"}, {"Pull", 3, "x1.5"}, {"Air", 2, "50 s"}}, paint = {rgb(222, 60, 74), rgb(240, 246, 214)}, about = "Smells like summer. Fish can't say no to it."},
	{key = "Frog", name = "Frog Umbrella", price = 150, reach = 80, pull = 1.25, air = 1.4, rows = {{"Reach", 4, "80"}, {"Pull", 2, "x1.25"}, {"Air", 2, "56 s"}}, paint = {rgb(86, 168, 72), rgb(206, 238, 168)}, about = "Two eyes on top. It spots fish from far away.", face = true},
	{key = "Shroom", name = "Mushroom Umbrella", price = 260, reach = 65, pull = 1.5, air = 2, rows = {{"Reach", 2, "65"}, {"Pull", 3, "x1.5"}, {"Air", 4, "80 s"}}, paint = {rgb(206, 56, 50), rgb(250, 246, 238)}, about = "It grew overnight. Nobody planted it."},
	{key = "Cloud", name = "Cloud Umbrella", price = 340, reach = 85, pull = 1.5, air = 1.75, rows = {{"Reach", 4, "85"}, {"Pull", 3, "x1.5"}, {"Air", 3, "70 s"}}, paint = {rgb(84, 142, 204), rgb(250, 250, 252)}, about = "Keeps the rain off. Makes a little of its own."},
	{key = "Jelly", name = "Jellyfish Umbrella", price = 450, reach = 75, pull = 1.7, air = 2.4, rows = {{"Reach", 3, "75"}, {"Pull", 3, "x1.7"}, {"Air", 5, "96 s"}}, paint = {rgb(200, 78, 170), rgb(238, 208, 252)}, about = "Glows in the dark and never runs out of breath.", fx = {light = rgb(255, 130, 220)}},
	{key = "Shark", name = "Shark Umbrella", price = 600, reach = 80, pull = 2.2, air = 1.6, rows = {{"Reach", 4, "80"}, {"Pull", 5, "x2.2"}, {"Air", 3, "64 s"}}, paint = {rgb(82, 110, 136), rgb(232, 238, 242)}, about = "It looks like it bites. Only fish have to worry.", face = true},
	{key = "Galaxy", name = "Galaxy Umbrella", price = 900, reach = 95, pull = 2, air = 2, rows = {{"Reach", 5, "95"}, {"Pull", 4, "x2"}, {"Air", 4, "80 s"}}, paint = {rgb(66, 42, 140), rgb(178, 150, 236)}, about = "Full of stars. Don't ask how they got in.", fx = {light = rgb(150, 130, 255), spark = rgb(214, 206, 255)}},
	{key = "Golden", name = "Golden Umbrella", price = 1500, reach = 100, pull = 2.4, air = 2.5, rows = {{"Reach", 5, "100"}, {"Pull", 5, "x2.4"}, {"Air", 5, "100 s"}}, paint = {rgb(206, 144, 28), rgb(255, 236, 160)}, about = "The finest umbrella in the whole sea.", fx = {light = rgb(255, 214, 120), spark = rgb(255, 226, 130)}},
}

-- model = which shape it uses, paint = its colours (body, fins), size = how big, energy = how long the fight is, value = coins. The names are saved too
G.FISH = {
	-- puddle worlds
	["Puddle Perch"] = {color = rgb(120, 215, 170), size = 3, speed = 22, energy = 65, turn = 1.6, wild = 0.6, value = 5, kg = {0.4, 1.6}},
	["Lanternfish"] = {color = rgb(255, 196, 110), size = 3.4, speed = 27, energy = 90, turn = 1.4, wild = 0.7, value = 10, kg = {1.2, 4}},
	["Duskfin"] = {color = rgb(225, 120, 110), size = 4.6, speed = 33, energy = 130, turn = 0.9, wild = 1, value = 25, kg = {4, 11}},
	["Stormray"] = {color = rgb(190, 150, 255), size = 5, speed = 39, energy = 170, turn = 0.6, wild = 1.2, value = 60, kg = {18, 46}},
	-- one special fish under each far island
	["Mossback"] = {model = "Duskfin", paint = {rgb(74, 128, 72), rgb(140, 178, 84)}, color = rgb(140, 200, 110), size = 5.4, speed = 31, energy = 140, turn = 1, wild = 0.9, value = 40, kg = {6, 16}},
	["Emberkoi"] = {model = "Puddle Perch", paint = {rgb(238, 108, 52), rgb(255, 226, 190)}, color = rgb(255, 150, 80), size = 4.6, speed = 35, energy = 135, turn = 0.8, wild = 1, value = 45, kg = {3, 9}},
	["Sporefin"] = {model = "Lanternfish", paint = {rgb(140, 92, 206), rgb(236, 120, 190)}, color = rgb(210, 140, 250), size = 4.4, speed = 32, energy = 145, turn = 0.8, wild = 1.1, value = 48, kg = {2, 8}},
	["Glasswing"] = {model = "Stormray", paint = {rgb(168, 224, 244), rgb(214, 242, 252)}, clear = 0.3, color = rgb(180, 236, 255), size = 5.4, speed = 41, energy = 180, turn = 0.6, wild = 1.2, value = 85, kg = {14, 38}},
	["Crown Ray"] = {model = "Stormray", paint = {rgb(230, 178, 72), rgb(250, 214, 120)}, color = rgb(255, 216, 120), size = 6.4, speed = 43, energy = 210, turn = 0.55, wild = 1.3, value = 120, kg = {30, 80}},
	["Pennyfin"] = {model = "Puddle Perch", paint = {rgb(206, 126, 66), rgb(250, 206, 110)}, color = rgb(250, 194, 112), size = 3.8, speed = 31, energy = 110, turn = 0.9, wild = 0.9, value = 35, kg = {1, 4}},
	["Bonefin"] = {model = "Duskfin", paint = {rgb(238, 228, 206), rgb(200, 96, 82)}, color = rgb(244, 232, 206), size = 5, speed = 33, energy = 135, turn = 0.9, wild = 1, value = 42, kg = {5, 13}},
	["Cindermaw"] = {model = "Lanternfish", paint = {rgb(60, 46, 54), rgb(255, 122, 48)}, color = rgb(255, 156, 86), size = 5.2, speed = 35, energy = 150, turn = 0.8, wild = 1.1, value = 52, kg = {6, 18}},
	["Rust Snapper"] = {model = "Puddle Perch", paint = {rgb(176, 98, 64), rgb(228, 168, 112)}, color = rgb(232, 158, 110), size = 4.4, speed = 30, energy = 115, turn = 1, wild = 0.9, value = 34, kg = {3, 10}},
	["Glimmerfin"] = {model = "Lanternfish", paint = {rgb(250, 206, 110), rgb(130, 226, 220)}, color = rgb(255, 224, 146), size = 4, speed = 31, energy = 125, turn = 0.9, wild = 1, value = 44, kg = {1, 5}},
	["Voidray"] = {model = "Stormray", paint = {rgb(46, 40, 96), rgb(96, 226, 220)}, color = rgb(136, 226, 240), size = 7, speed = 45, energy = 230, turn = 0.55, wild = 1.3, value = 150, kg = {40, 110}},
	-- the Skyfall: these fly
	["Sunscale"] = {model = "Puddle Perch", paint = {rgb(250, 190, 66), rgb(255, 128, 78)}, color = rgb(255, 214, 110), size = 3, speed = 21, energy = 55, turn = 1.7, wild = 0.5, value = 6, kg = {0.3, 1.4}},
	["Bluerunner"] = {model = "Duskfin", paint = {rgb(52, 112, 206), rgb(120, 190, 240)}, color = rgb(130, 190, 255), size = 4, speed = 32, energy = 95, turn = 1.1, wild = 0.8, value = 14, kg = {2, 7}},
	["Sand Skate"] = {model = "Stormray", paint = {rgb(206, 178, 130), rgb(228, 206, 164)}, color = rgb(236, 210, 160), size = 4.4, speed = 28, energy = 105, turn = 1, wild = 0.7, value = 20, kg = {5, 14}},
	["Gloomjaw"] = {model = "Lanternfish", paint = {rgb(54, 48, 84), rgb(96, 82, 140)}, color = rgb(170, 160, 240), size = 5.8, speed = 36, energy = 165, turn = 0.8, wild = 1.1, value = 55, kg = {9, 26}},
	["Old Trenchlight"] = {model = "Lanternfish", paint = {rgb(36, 60, 78), rgb(70, 214, 206)}, color = rgb(110, 240, 230), size = 10, speed = 44, energy = 260, turn = 0.5, wild = 1.3, value = 180, kg = {60, 160}},
	["Kitefin"] = {model = "Duskfin", paint = {rgb(250, 142, 120), rgb(96, 206, 206)}, color = rgb(255, 176, 150), size = 5, speed = 34, energy = 130, turn = 0.9, wild = 1, value = 44, kg = {2, 6}},
	["Cloudray"] = {model = "Stormray", paint = {rgb(252, 240, 236), rgb(250, 190, 200)}, color = rgb(255, 224, 226), size = 7, speed = 40, energy = 185, turn = 0.6, wild = 1.1, value = 90, kg = {10, 32}},
	-- the Big Bath
	["Soapfin"] = {model = "Puddle Perch", paint = {rgb(248, 160, 190), rgb(255, 236, 242)}, color = rgb(255, 186, 208), size = 4, speed = 25, energy = 75, turn = 1.3, wild = 0.7, value = 16, kg = {0.2, 1}},
	["Rubberfin"] = {model = "Duskfin", paint = {rgb(252, 208, 66), rgb(244, 130, 58)}, color = rgb(255, 220, 100), size = 5, speed = 31, energy = 120, turn = 1, wild = 1, value = 36, kg = {1, 4}},
	["Bubble Ray"] = {model = "Stormray", paint = {rgb(190, 232, 250), rgb(232, 206, 250)}, clear = 0.4, color = rgb(206, 240, 255), size = 6, speed = 38, energy = 170, turn = 0.7, wild = 1.1, value = 74, kg = {3, 12}},
	-- the Upfall
	["Moonlamp"] = {model = "Lanternfish", paint = {rgb(70, 86, 168), rgb(130, 236, 220)}, color = rgb(150, 245, 230), size = 5, speed = 33, energy = 130, turn = 0.9, wild = 0.9, value = 46, kg = {2, 9}},
	["Upstreamer"] = {model = "Duskfin", paint = {rgb(96, 82, 190), rgb(110, 220, 250)}, color = rgb(160, 160, 255), size = 5.6, speed = 37, energy = 155, turn = 0.8, wild = 1.1, value = 62, kg = {5, 15}},
	["Starry Ray"] = {model = "Stormray", paint = {rgb(48, 44, 110), rgb(250, 206, 130)}, color = rgb(255, 226, 160), size = 7, speed = 44, energy = 220, turn = 0.55, wild = 1.3, value = 125, kg = {25, 70}},
}
for name, k in G.FISH do k.name = name k.model = k.model or name end
function G.worth(k, kg) return math.round(k.value * (0.7 + 0.6 * (kg - k.kg[1]) / (k.kg[2] - k.kg[1]))) end -- heavier is worth more

-- the job board in town: how many somebody wants of one fish, and where it lives. pay = what you get on top of the fish itself
G.JOBS = {
	{fish = "Puddle Perch", n = 3, where = "under any puddle"},
	{fish = "Lanternfish", n = 3, where = "under any puddle"},
	{fish = "Duskfin", n = 2, where = "under this town"},
	{fish = "Pennyfin", n = 2, where = "under this town"},
	{fish = "Stormray", n = 1, where = "rare, under any puddle"},
	{fish = "Mossback", n = 2, where = "under Pinewatch"},
	{fish = "Bonefin", n = 2, where = "under Bonesand"},
	{fish = "Rust Snapper", n = 2, where = "under the Wreck"},
	{fish = "Glimmerfin", n = 2, where = "under the Keys"},
	{fish = "Moonlamp", n = 1, where = "in the Upfall"},
	{fish = "Emberkoi", n = 2, where = "under Maple Hollow"},
	{fish = "Cindermaw", n = 2, where = "under Cinder Steps"},
	{fish = "Sporefin", n = 2, where = "under Mushroom Mire"},
	{fish = "Glasswing", n = 1, where = "under Frostbell"},
	{fish = "Crown Ray", n = 1, where = "under the Sunken Court"},
	{fish = "Sunscale", n = 3, where = "up in the Skyfall"},
	{fish = "Kitefin", n = 1, where = "up in the Skyfall"},
	{fish = "Soapfin", n = 2, where = "in the Big Bath"},
}
-- what you can make better about yourself (PuddleMarket shows them, key U). steps: what it is at the start, then after each time you buy it. The keys are saved: never change them
G.UPGRADES = {
	{key = "Lungs", name = "Big Lungs", pic = "air", costs = {30, 80, 180, 400, 800}, steps = {0, 8, 16, 24, 32, 40}, says = function(v) return ("+%d s of breath"):format(v) end},
	{key = "Fins", name = "Fins", pic = "fins", costs = {40, 100, 220, 450, 900}, steps = {1, 1.06, 1.12, 1.18, 1.24, 1.3}, says = function(v) return ("Swim %d%% faster"):format(math.round(v * 100 - 100)) end},
	{key = "Grip", name = "Strong Hands", pic = "pull", costs = {40, 100, 220, 450, 900}, steps = {1, 0.93, 0.86, 0.8, 0.74, 0.68}, says = function(v) return ("Tire %d%% slower"):format(math.round(100 - v * 100)) end},
	{key = "Bag", name = "Bigger Bag", pic = "bag", costs = {25, 70, 160, 350, 700}, steps = {7, 10, 13, 16, 20, 24}, says = function(v) return ("Room for %d fish"):format(v) end},
	{key = "Boots", name = "Quick Boots", pic = "boots", costs = {30, 80, 170, 350, 700}, steps = {1, 1.06, 1.12, 1.18, 1.24, 1.3}, says = function(v) return ("Walk %d%% faster"):format(math.round(v * 100 - 100)) end},
	{key = "Bait", name = "Tasty Bait", pic = "bait", costs = {60, 150, 300, 600, 1200}, steps = {0, 0.25, 0.5, 0.8, 1.2, 1.7}, says = function(v) return ("Big ones %d%% more often"):format(math.round((1 - 0.5 ^ (1 + v)) * 200 - 100)) end},
}
function G.upgrade(key) for _, u in G.UPGRADES do if u.key == key then return u end end end
function G.stat(up, key) return G.upgrade(key).steps[(up[key] or 0) + 1] end -- up: how often you bought each one

-- selling. A fish in the bag: {name, kg, worth}. The bag has the newest one first
function G.wanted(time) return G.JOBS[time // 86400 % #G.JOBS + 1].fish end -- the fish of the day, it pays double. A new one at midnight UTC, the same for everybody
function G.price(f, wanted) return f.worth * (f.name == wanted and 2 or 1) end
function G.stow(bag, f, room) -- puts it in. No room left: the cheapest one goes for half the price, and you get that fish back from here
	table.insert(bag, 1, f)
	if #bag <= room then return nil, 0 end
	local worst = 1
	for i, o in bag do if o.worth <= bag[worst].worth then worst = i end end
	local out = table.remove(bag, worst)
	return out, out.worth // 2
end
for _, j in G.JOBS do j.pay = math.max(15, math.round(G.FISH[j.fish].value * j.n * 0.16) * 5) end
return G
