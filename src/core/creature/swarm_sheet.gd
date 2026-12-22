class_name SwarmSheet
extends CreatureSheet
## what the bodies of a swarm look like. a cut is the first picture of a size, the others stand to its right. orders has one for each body

enum Kind { CLUMPS = 1, PALE = 2, BURNS = 4, FLOCKS = 8 }

## which cut each body has
@export var sizes := PackedByteArray()
## of each body: is a clump of many in the mass, has pale wings that catch the light, has an eye that burns where it kills, is three in the tail
@export var kinds := PackedByteArray()
## from one picture to the next (px)
@export var stride := 0
## springs for each Swarm.Flight: least and most Hz, least and most damping
@export var springs := PackedVector4Array()
