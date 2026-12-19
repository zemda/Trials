class_name Nickname
extends RefCounted

const ADJECTIVES: PackedStringArray = [
	"Swift", "Brave", "Sneaky", "Lucky", "Grumpy", "Sleepy", "Mighty", "Clever", "Silent", "Wild",
	"Gentle", "Fierce", "Jolly", "Dizzy", "Fuzzy", "Cosmic", "Frosty", "Golden", "Hidden", "Ancient",
	"Bold", "Calm", "Daring", "Eager", "Fancy", "Giddy", "Happy", "Icy", "Jumpy", "Keen",
	"Lazy", "Merry", "Nimble", "Odd", "Proud", "Quick", "Rusty", "Shy", "Tiny", "Vivid",
	"Witty", "Zany", "Agile", "Breezy", "Crafty", "Dusty", "Electric", "Feral", "Glowing", "Hasty",
	"Iron", "Jade", "Loyal", "Misty", "Noble", "Polar", "Quiet", "Restless", "Stormy", "Tidy",
	"Velvet", "Wandering", "Amber", "Blazing", "Cheeky", "Dreamy", "Elder", "Flying", "Gloomy", "Humble",
	"Lunar", "Mellow", "Nocturnal", "Pale", "Radiant", "Scarlet", "Thorny", "Wicked", "Arctic", "Bouncy",
	"Curious", "Drowsy", "Epic", "Frozen", "Ghostly", "Hollow", "Jagged", "Kind", "Lonely", "Mystic",
	"Neon", "Patient", "Royal", "Salty", "Tricky", "Wary", "Astral", "Bitter", "Crimson", "Dapper",
	"Emerald", "Fearless", "Grim", "Hungry", "Ivory", "Lively", "Midnight", "Nervous", "Peppy", "Rapid",
	"Shady", "Twilight", "Vagrant", "Wobbly", "Ashen", "Burning", "Chilly", "Distant", "Endless", "Feisty",
	"Gallant", "Howling", "Infinite", "Lost", "Molten", "Pixel",
]

const ANIMALS: PackedStringArray = [
	"Otter", "Lynx", "Fox", "Owl", "Wolf", "Badger", "Falcon", "Heron", "Moth", "Newt",
	"Panda", "Raven", "Seal", "Tiger", "Viper", "Wombat", "Yak", "Zebra", "Bat", "Crane",
	"Deer", "Eagle", "Ferret", "Gecko", "Hare", "Ibis", "Jackal", "Koala", "Lemur", "Mole",
	"Narwhal", "Ocelot", "Puffin", "Quail", "Rabbit", "Shark", "Toad", "Urchin", "Vole", "Walrus",
	"Alpaca", "Bison", "Cobra", "Dingo", "Egret", "Finch", "Gull", "Hyena", "Iguana", "Jaguar",
	"Kiwi", "Llama", "Magpie", "Numbat", "Orca", "Pika", "Quokka", "Robin", "Stoat", "Tapir",
	"Weasel", "Beaver", "Camel", "Dove", "Elk", "Frog", "Goose", "Hawk", "Impala", "Kestrel",
	"Lizard", "Marten", "Octopus", "Parrot", "Rhino", "Sparrow", "Turtle", "Vulture", "Wren", "Bear",
	"Cougar", "Donkey", "Emu", "Gibbon", "Hornet", "Lobster", "Mantis", "Osprey", "Penguin", "Raccoon",
	"Salmon", "Tortoise", "Wasp", "Beetle", "Cricket", "Dragonfly", "Firefly", "Gopher", "Hedgehog", "Lark",
	"Mink", "Panther", "Starling", "Swan", "Squid", "Mongoose", "Moose", "Pelican", "Possum", "Skunk",
	"Sloth", "Snail", "Spider", "Stork", "Shrew", "Tuna", "Yeti", "Wisp", "Lurker", "Spitter",
	"Crab", "Dolphin", "Gazelle", "Goat", "Ibex", "Koi", "Mouse", "Oryx",
]


static func from_id(player_id: String) -> String:
	var value := _hash(player_id)
	var adjective := ADJECTIVES[value % ADJECTIVES.size()]
	@warning_ignore("integer_division")
	value /= ADJECTIVES.size()
	var animal := ANIMALS[value % ANIMALS.size()]
	@warning_ignore("integer_division")
	value /= ANIMALS.size()
	return "%s%s%02d" % [adjective, animal, value % 100]


static func _hash(text: String) -> int:
	var value := 0x811c9dc5
	for byte in text.to_utf8_buffer():
		value = ((value ^ byte) * 0x01000193) & 0xffffffff
	return value
