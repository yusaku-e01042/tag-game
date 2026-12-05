-- Building builder: paste this whole file into Studio's command bar and run it (Cmd+Enter).
-- It creates Workspace.Building: a closed 4-floor building around the spawn point,
-- with stairs, room walls, crates to hide behind and ceiling lights.
-- Running it again deletes the old Workspace.Building and builds a fresh one.
-- This file is NOT synced by Rojo; it only places parts in edit mode.

local FLOORS = 4
local FLOOR_HEIGHT = 16
local HALF = 48 -- the inside is 96 x 96 studs, centered on the spawn point
local WALL_THICKNESS = 2
local SLAB_THICKNESS = 1
local GROUND_FLOOR_THICKNESS = 0.2

-- Stairs: 16 steps of 1 stud up and 2 studs deep, along one side wall
local STAIR_WIDTH = 10
local STAIR_START_Z = -16
local STEP_DEPTH = 2
local STEP_RISE = 1
local STEP_COUNT = FLOOR_HEIGHT / STEP_RISE
local STAIR_END_Z = STAIR_START_Z + STEP_COUNT * STEP_DEPTH

local RAIL_HEIGHT = 3
local RAIL_THICKNESS = 0.5
local INNER_WALL_THICKNESS = 1
local CRATE_SIZE = 6
local LAMP_RANGE = 30
local LAMP_BRIGHTNESS = 0.6

local WALL_COLOR = Color3.fromRGB(120, 115, 110)
local INNER_WALL_COLOR = Color3.fromRGB(95, 105, 120)
local STAIR_COLOR = Color3.fromRGB(150, 110, 80)
local RAIL_COLOR = Color3.fromRGB(60, 60, 60)
local CRATE_COLOR = Color3.fromRGB(170, 130, 70)
local LAMP_COLOR = Color3.fromRGB(230, 220, 190)
-- One floor color per level, so players can tell which floor they are on
local FLOOR_COLORS = {
	Color3.fromRGB(80, 120, 80),
	Color3.fromRGB(80, 100, 150),
	Color3.fromRGB(150, 100, 80),
	Color3.fromRGB(130, 90, 150),
}

local old = workspace:FindFirstChild("Building")
if old then
	old:Destroy()
end

local building = Instance.new("Model")
building.Name = "Building"

local function makeFolder(name, parent)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function makePart(parent, name, size, position, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- A box given by its min and max corners (easier to read than center + size)
local function makeBox(parent, name, minX, minY, minZ, maxX, maxY, maxZ, color, material)
	local size = Vector3.new(maxX - minX, maxY - minY, maxZ - minZ)
	local center = Vector3.new((minX + maxX) / 2, (minY + maxY) / 2, (minZ + maxZ) / 2)
	return makePart(parent, name, size, center, color, material)
end

-- Stairs from floor `level` go up on the east side (+X) for odd levels and the west side for even ones,
-- so a staircase never stands in the hole of the one below it
local function stairMinMaxX(level)
	if level % 2 == 1 then
		return HALF - STAIR_WIDTH, HALF
	end
	return -HALF, -HALF + STAIR_WIDTH
end

local function floorTopY(level)
	return (level - 1) * FLOOR_HEIGHT
end

-- Outer walls and roof ---------------------------------------------------------
local shell = makeFolder("Shell", building)
local totalHeight = FLOORS * FLOOR_HEIGHT + SLAB_THICKNESS
local outer = HALF + WALL_THICKNESS
makeBox(shell, "WallNorth", -outer, 0, HALF, outer, totalHeight, outer, WALL_COLOR)
makeBox(shell, "WallSouth", -outer, 0, -outer, outer, totalHeight, -HALF, WALL_COLOR)
makeBox(shell, "WallEast", HALF, 0, -HALF, outer, totalHeight, HALF, WALL_COLOR)
makeBox(shell, "WallWest", -outer, 0, -HALF, -HALF, totalHeight, HALF, WALL_COLOR)
-- Same height as a floor slab would be, so the 4th floor ceiling matches the other floors
local roofTop = FLOORS * FLOOR_HEIGHT
makeBox(shell, "Roof", -outer, roofTop - SLAB_THICKNESS, -outer, outer, roofTop, outer, WALL_COLOR)

-- Floor slab with a hole above the stairs that come up from the floor below
local function makeFloorWithHole(parent, level, holeMinX, holeMaxX)
	local top = floorTopY(level)
	local bottom = top - SLAB_THICKNESS
	local color = FLOOR_COLORS[level]
	if holeMinX > -HALF then
		makeBox(parent, "Floor", -HALF, bottom, -HALF, holeMinX, top, HALF, color)
	end
	if holeMaxX < HALF then
		makeBox(parent, "Floor", holeMaxX, bottom, -HALF, HALF, top, HALF, color)
	end
	makeBox(parent, "Floor", holeMinX, bottom, -HALF, holeMaxX, top, STAIR_START_Z, color)
	makeBox(parent, "Floor", holeMinX, bottom, STAIR_END_Z, holeMaxX, top, HALF, color)

	-- Railings on the open sides of the hole (the top of the stairs stays open)
	local railBottom = top
	local railTop = top + RAIL_HEIGHT
	local innerX = if holeMinX > -HALF then holeMinX else holeMaxX
	makeBox(
		parent,
		"Rail",
		innerX - RAIL_THICKNESS / 2,
		railBottom,
		STAIR_START_Z,
		innerX + RAIL_THICKNESS / 2,
		railTop,
		STAIR_END_Z,
		RAIL_COLOR
	)
	makeBox(
		parent,
		"Rail",
		holeMinX,
		railBottom,
		STAIR_START_Z - RAIL_THICKNESS,
		holeMaxX,
		railTop,
		STAIR_START_Z,
		RAIL_COLOR
	)
end

local function makeStairs(parent, level)
	local minX, maxX = stairMinMaxX(level)
	local baseY = floorTopY(level)
	for step = 1, STEP_COUNT do
		local z = STAIR_START_Z + (step - 1) * STEP_DEPTH
		makeBox(parent, "Step", minX, baseY, z, maxX, baseY + step * STEP_RISE, z + STEP_DEPTH, STAIR_COLOR)
	end
end

-- Room walls and crates to hide behind. They keep away from the stairs (|x| > 38)
-- and from the spawn point in the middle of the 1st floor.
local function makeRooms(parent, level)
	local bottom = floorTopY(level)
	local top = bottom + FLOOR_HEIGHT - SLAB_THICKNESS
	local t = INNER_WALL_THICKNESS / 2
	for _, side in { -1, 1 } do
		local z = side * 26
		-- Long walls with a 16-stud doorway in the middle
		makeBox(parent, "RoomWall", -36, bottom, z - t, -8, top, z + t, INNER_WALL_COLOR)
		makeBox(parent, "RoomWall", 8, bottom, z - t, 36, top, z + t, INNER_WALL_COLOR)
		-- Short walls that split the far side into rooms
		for _, x in { -22, 22 } do
			local nearZ = side * 26
			local farZ = side * 40
			makeBox(
				parent,
				"RoomWall",
				x - t,
				bottom,
				math.min(nearZ, farZ),
				x + t,
				top,
				math.max(nearZ, farZ),
				INNER_WALL_COLOR
			)
		end
	end
	for _, position in { { -16, -12 }, { 16, 12 }, { -28, 34 }, { 30, -36 } } do
		local x, z = position[1], position[2]
		local h = CRATE_SIZE / 2
		makeBox(parent, "Crate", x - h, bottom, z - h, x + h, bottom + CRATE_SIZE, z + h, CRATE_COLOR, Enum.Material.Wood)
	end
end

local function makeLamps(parent, level)
	local ceiling = floorTopY(level) + FLOOR_HEIGHT - SLAB_THICKNESS
	for _, position in { { -24, -24 }, { 24, -24 }, { -24, 24 }, { 24, 24 }, { 0, 0 } } do
		local lamp = makePart(
			parent,
			"Lamp",
			Vector3.new(4, 0.4, 4),
			Vector3.new(position[1], ceiling - 0.2, position[2]),
			LAMP_COLOR,
			Enum.Material.Neon
		)
		lamp.CanCollide = false
		local light = Instance.new("PointLight")
		light.Range = LAMP_RANGE
		light.Brightness = LAMP_BRIGHTNESS
		light.Parent = lamp
	end
end

-- Floors -------------------------------------------------------------------------
for level = 1, FLOORS do
	local floorFolder = makeFolder(`Floor{level}`, building)
	if level == 1 then
		-- Thin colored floor on top of the baseplate
		makeBox(floorFolder, "Floor", -HALF, 0, -HALF, HALF, GROUND_FLOOR_THICKNESS, HALF, FLOOR_COLORS[1])
	else
		local holeMinX, holeMaxX = stairMinMaxX(level - 1)
		makeFloorWithHole(floorFolder, level, holeMinX, holeMaxX)
	end
	if level < FLOORS then
		makeStairs(floorFolder, level)
	end
	makeRooms(floorFolder, level)
	makeLamps(floorFolder, level)
end

building.Parent = workspace
print("Building ready: Workspace.Building")
