class_name PhysicsLayers
## Collision layer bits (names are also set in Project Settings > Layer Names > 2D Physics).

const WORLD := 1 << 0       ## Anything that blocks walking (walls, obstacles, region edges)
const THROW_BLOCK := 1 << 1 ## Also blocks thrown units: region edges only. Low obstacles can be thrown over.
const RED_UNITS := 1 << 2
const BLUE_UNITS := 1 << 3
