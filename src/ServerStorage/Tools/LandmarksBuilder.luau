-- Path:     ServerStorage.Tools.LandmarksBuilder (ModuleScript)
-- Purpose:  Editor tool that adds the impossible rooms to the Office. Never runs in the game.
-- Use:      run OfficeBuilder first, then:  require(game.ServerStorage.Tools.LandmarksBuilder:Clone())()
-- Depends:  the walls, furniture and lights that OfficeBuilder makes.
-- Rooms:    Lightwell (west), UpsideDownOffice and ShrinkingCorridor (east), Records (south), ClockWall.
return function()
	local office = workspace.Map.Office
	local V, C3, M = Vector3.new, Color3.fromRGB, Enum.Material
	local WALL, TRIM, CARPET, BEIGE, DARK = C3(196, 188, 150), C3(120, 112, 88), C3(112, 108, 96), C3(168, 160, 136), C3(24, 24, 24)
	local random = Random.new(307)

	for _, folder in { office.Static, office.Lights, office.Interactables, office.Markers } do
		for _, item in folder:GetChildren() do
			if item:GetAttribute("IsLandmark") then
				item:Destroy()
			end
		end
	end
	local function group(name: string): Folder
		local folder = Instance.new("Folder")
		folder.Name = name
		folder:SetAttribute("IsLandmark", true)
		folder.Parent = office.Static
		return folder
	end
	local function part(parent, name, size, cframe, color, material, options)
		local block = Instance.new("Part")
		block.Name = name
		block.Anchored = true
		block.Size = size
		block.CFrame = if typeof(cframe) == "Vector3" then CFrame.new(cframe) else cframe
		block.Color = color
		block.Material = material or M.SmoothPlastic
		for key, value in options or {} do
			(block :: any)[key] = value
		end
		block.Parent = parent
		return block
	end
	-- A block given by its two corners.
	local function box(parent, name, a, b, color, material, options)
		return part(parent, name, b - a, (a + b) / 2, color, material, options)
	end

	-- Cuts a doorway through every shell part that the box touches.
	local function cut(a: Vector3, b: Vector3)
		for _, wall in office.Static.Shell:GetDescendants() do
			if not wall:IsA("BasePart") then
				continue
			end
			local low, high = wall.Position - wall.Size / 2, wall.Position + wall.Size / 2
			if not (low.X < b.X and high.X > a.X and low.Y < b.Y and high.Y > a.Y and low.Z < b.Z and high.Z > a.Z) or high.Y <= 0.02 then
				continue
			end
			local axis = if wall.Size.X > wall.Size.Z then "X" else "Z"
			local function piece(from: Vector3, to: Vector3)
				local size = to - from
				if size.X > 0.05 and size.Y > 0.05 and size.Z > 0.05 then
					local copy = wall:Clone()
					copy.Size = size
					copy.Position = (from + to) / 2
					copy.Parent = wall.Parent
				end
			end
			if axis == "X" then
				piece(low, V(a.X, high.Y, high.Z))
				piece(V(b.X, low.Y, low.Z), high)
				piece(V(a.X, b.Y, low.Z), V(b.X, high.Y, high.Z))
			else
				piece(low, V(high.X, high.Y, a.Z))
				piece(V(low.X, low.Y, b.Z), high)
				piece(V(low.X, b.Y, a.Z), V(high.X, high.Y, b.Z))
			end
			wall:Destroy()
		end
	end
	local function light(name: string, cframe: CFrame, isFlickering: boolean?)
		local bank = office.Lights.Stairwell_Light_01:Clone()
		bank.Name = name
		bank:SetAttribute("IsLandmark", true)
		bank:SetAttribute("IsPowered", true)
		bank:SetAttribute("IsFlickering", isFlickering == true)
		bank:PivotTo(cframe)
		bank.Parent = office.Lights
		return bank
	end
	local function patrol(index: number, position: Vector3)
		local point = office.Markers.PatrolPoint_01:Clone()
		point.Name = string.format("PatrolPoint_%02d", index)
		point:SetAttribute("IsLandmark", true)
		point.Position = position
		point.Parent = office.Markers
	end
	local function battery(index: number, position: Vector3)
		local item = office.Interactables.Battery_01:Clone()
		item.Name = string.format("Battery_%02d", index)
		item:SetAttribute("IsLandmark", true)
		item.Position = position
		item.Parent = office.Interactables
	end
	local furniture = office.Static.Furniture
	if not furniture:FindFirstChild("WallClock") then -- OfficeBuilder removes it
		game.ServerStorage.Tools.WallClock:Clone().Parent = furniture
	end

	-- 1. LIGHTWELL. The office goes on forever, up and down. One desk hangs in the middle of it.
	do
		local g = group("Lightwell")
		cut(V(-1, 0, 57), V(1, 8, 63))
		local x0, x1, z0, z1, low, high = -72, -0.6, 24, 96, -99, 99
		local cosmetic = { CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
		box(g, "Top", V(x0, high, z0), V(x1, high + 1, z1), DARK, nil, cosmetic)
		box(g, "Bottom", V(x0, low - 1, z0), V(x1, low, z1), DARK, nil, cosmetic)
		box(g, "FacadeNorth", V(x0, low, z0 - 1), V(x1, high, z0), WALL, M.Concrete, cosmetic)
		box(g, "FacadeSouth", V(x0, low, z1), V(x1, high, z1 + 1), WALL, M.Concrete, cosmetic)
		box(g, "FacadeWest", V(x0 - 1, low, z0), V(x0, high, z1), WALL, M.Concrete, cosmetic)
		box(g, "FacadeEastUpper", V(x1, 11, z0), V(x1 + 0.1, high, z1), WALL, M.Concrete, cosmetic)
		box(g, "FacadeEastLower", V(x1, low, z0), V(x1 + 0.1, -1, z1), WALL, M.Concrete, cosmetic)
		for floor = -8, 8 do
			local y = floor * 11 + 5
			for column = 0, 5 do
				local along = 6 + column * 12
				for side = 1, 4 do
					if side == 4 and floor == 0 then
						continue
					end
					local isLit = random:NextNumber() < 0.34
					local color = if isLit then C3(214, 196, 120) else C3(20, 24, 22)
					local material = if isLit then M.Neon else M.Glass
					local size = if side <= 2 then V(9, 5, 0.3) else V(0.3, 5, 9)
					local position = if side == 1 then V(x0 + along, y, z0)
						elseif side == 2 then V(x0 + along, y, z1)
						elseif side == 3 then V(x0, y, z0 + along)
						else V(x1, y, z0 + along)
					part(g, "Window", size, position, color, material, cosmetic)
				end
			end
		end
		-- Someone stands in a lit window straight across.
		part(g, "WatcherWindow", V(0.4, 5, 9), V(x0 + 0.1, 5, 66), C3(120, 104, 56), M.Neon, cosmetic)
		part(g, "WatcherBody", V(0.1, 3.2, 1.3), V(x0 + 0.4, 4.1, 66), C3(8, 8, 8), nil, cosmetic)
		part(g, "WatcherHead", V(0.1, 0.9, 0.8), V(x0 + 0.4, 6.1, 66), C3(8, 8, 8), nil, cosmetic)

		box(g, "Bridge", V(-28, -1, 57), V(-0.5, 0, 63), CARPET, M.Fabric)
		box(g, "Island", V(-46, -1, 51), V(-28, 0, 69), CARPET, M.Fabric)
		local function rail(a: Vector3, b: Vector3)
			box(g, "RailTop", a + V(0, 3.4, 0), b + V(0, 3.6, 0), TRIM, M.Metal)
			box(g, "RailMiddle", a + V(0, 1.7, 0), b + V(0, 1.85, 0), TRIM, M.Metal, { CastShadow = false })
			box(g, "RailBarrier", a, b + V(0, 14, 0), TRIM, nil, { Transparency = 1, CanQuery = false, CastShadow = false })
		end
		rail(V(-28, 0, 57), V(-0.5, 0, 57.2))
		rail(V(-28, 0, 62.8), V(-0.5, 0, 63))
		rail(V(-46, 0, 51), V(-28, 0, 51.2))
		rail(V(-46, 0, 68.8), V(-28, 0, 69))
		rail(V(-46, 0, 51), V(-45.8, 0, 69))
		rail(V(-28.2, 0, 51), V(-28, 0, 57))
		rail(V(-28.2, 0, 63), V(-28, 0, 69))
		local desk, chair, monitor = furniture.Desk_01:Clone(), furniture.Chair_01:Clone(), furniture.Monitor_01:Clone()
		local shift = CFrame.new(-39, 0, 60) * CFrame.Angles(0, math.rad(-90), 0) * CFrame.new(-23, 0, -63.5)
		for _, item in { desk, chair, monitor } do
			item:PivotTo(shift * item:GetPivot())
			item.Parent = g
		end
		light("Lightwell_Light_01", CFrame.new(-37, 11, 60))
		part(g, "LampCord", V(0.15, 88, 0.15), V(-37, 55, 60), DARK, nil, cosmetic)
		patrol(21, V(-31, 1, 60))
	end

	-- 2. UPSIDE DOWN OFFICE. The room where everyone starts, on the ceiling.
	do
		local g = group("UpsideDownOffice")
		cut(V(159, 0, 57), V(161, 8, 63))
		box(g, "Floor", V(160.5, -1, 44), V(209, 0, 76), C3(206, 202, 184), M.Plaster)
		box(g, "Ceiling", V(160.5, 11, 44), V(209, 12, 76), CARPET, M.Fabric)
		box(g, "WallNorth", V(160.5, 0, 43), V(210, 11, 44), WALL, M.Plaster)
		box(g, "WallSouth", V(160.5, 0, 76), V(210, 11, 77), WALL, M.Plaster)
		box(g, "WallEast", V(209, 0, 44), V(210, 11, 76), WALL, M.Plaster)
		box(g, "TrimNorth", V(160.5, 10.5, 44), V(209, 11, 44.1), TRIM, M.Wood)
		box(g, "TrimSouth", V(160.5, 10.5, 75.9), V(209, 11, 76), TRIM, M.Wood)
		box(g, "TrimEast", V(208.9, 10.5, 44), V(209, 11, 76), TRIM, M.Wood)
		for x = 164.5, 205, 4 do
			box(g, "TileLine", V(x, 0, 44), V(x + 0.1, 0.02, 76), TRIM, nil, { CanCollide = false, CastShadow = false })
		end
		for z = 48, 72, 4 do
			box(g, "TileLine", V(160.5, 0, z), V(209, 0.02, z + 0.1), TRIM, nil, { CanCollide = false, CastShadow = false })
		end
		local flip = CFrame.new(137, 11, 76) * CFrame.Angles(math.pi, 0, 0)
		for _, item in furniture:GetChildren() do
			local position = item:GetPivot().Position
			if position.X > 25 and position.X < 71 and position.Z > 0 and position.Z < 31 then
				local copy = item:Clone()
				copy:PivotTo(flip * item:GetPivot())
				copy.Parent = g
			end
		end
		for index, x in { 173, 185, 197 } do
			local bank = light(string.format("UpsideDown_Light_%02d", index), CFrame.new(x, 0.08, 60) * CFrame.Angles(math.pi, 0, 0), index == 2)
			for _, item in bank:GetDescendants() do
				if item:IsA("BasePart") then
					item.CanCollide = false
				end
			end
		end
		battery(5, V(204, 0.25, 47))
		patrol(22, V(180, 1, 52))
	end

	-- 3. SHRINKING CORRIDOR. It looks long. It is only small.
	do
		local g = group("ShrinkingCorridor")
		cut(V(159, 0, 79), V(161, 8, 85))
		local length, startHeight, endHeight, startWidth, endWidth = 34, 8, 3.4, 6, 3
		box(g, "Floor", V(160.5, -1, 78), V(196, 0, 86), CARPET, M.Fabric)
		local function slab(name: string, from: Vector3, to: Vector3, size: (number) -> Vector3, push: Vector3)
			local cframe = CFrame.lookAt((from + to) / 2, to)
			part(g, name, size((to - from).Magnitude), cframe * CFrame.new(push), WALL, M.Plaster)
		end
		local x0, x1 = 160.5, 160.5 + length
		slab("Ceiling", V(x0, startHeight, 82), V(x1, endHeight, 82), function(n) return V(8, 0.5, n) end, V(0, 0.25, 0))
		slab("WallNorth", V(x0, 4, 82 - startWidth / 2), V(x1, 4, 82 - endWidth / 2), function(n) return V(0.5, 10, n) end, V(-0.25, 0, 0))
		slab("WallSouth", V(x0, 4, 82 + startWidth / 2), V(x1, 4, 82 + endWidth / 2), function(n) return V(0.5, 10, n) end, V(0.25, 0, 0))
		box(g, "EndWall", V(x1 - 0.2, 0, 79), V(x1 + 0.8, 8, 85), WALL, M.Plaster)
		box(g, "TinyDoor", V(x1 - 0.4, 0.15, 81.1), V(x1 - 0.2, 2.6, 82.9), C3(96, 50, 44), M.Wood)
		local glow = box(g, "LightUnderDoor", V(x1 - 0.45, 0, 81.1), V(x1 - 0.2, 0.15, 82.9), C3(255, 214, 140), M.Neon)
		local pointLight = Instance.new("PointLight")
		pointLight.Color = glow.Color
		pointLight.Range = 9
		pointLight.Brightness = 1.2
		pointLight.Parent = glow
		battery(6, V(x1 - 3, 0.25, 82))
	end

	-- 4. RECORDS. Filing cabinets as high as the light goes, and a circle of chairs around one.
	do
		local g = group("Records")
		cut(V(3, 0, 111), V(9, 8, 113))
		local x0, x1, z0, z1, height = 0, 40, 112.5, 152, 66
		box(g, "Floor", V(x0, -1, z0), V(x1, 0, z1), C3(70, 66, 58), M.Concrete)
		box(g, "Roof", V(x0, height, z0), V(x1, height + 1, z1), DARK)
		box(g, "WallWest", V(x0 - 1, 0, z0), V(x0, height, z1), DARK, M.Concrete)
		box(g, "WallEast", V(x1, 0, z0), V(x1 + 1, height, z1), DARK, M.Concrete)
		box(g, "WallSouth", V(x0, 0, z1), V(x1, height, z1 + 1), DARK, M.Concrete)
		box(g, "WallNorthUpper", V(x0, 11, z0 - 0.5), V(x1, height, z0 + 0.5), DARK, M.Concrete)
		local colors = { BEIGE, C3(120, 122, 112), C3(98, 104, 92), C3(150, 140, 112) }
		local function column(position: Vector3, outward: Vector3, bottom: number)
			local color = colors[random:NextInteger(1, #colors)]
			for y = bottom, height - 5.5, 5.5 do
				local pull = if y > 8 and random:NextNumber() < 0.12 then 1.8 else random:NextNumber(0, 0.12)
				local size = if outward.X ~= 0 then V(3, 5.35, 3.8) else V(3.8, 5.35, 3)
				part(g, "Cabinet", size, position + V(0, y + 2.75, 0) + outward * pull, color, M.Metal, { CastShadow = y < 12 })
				if y < 24 then
					for _, handleHeight in { 1.4, 4 } do
						local handleSize = if outward.X ~= 0 then V(0.15, 0.25, 1.2) else V(1.2, 0.25, 0.15)
						part(g, "Handle", handleSize, position + V(0, y + handleHeight, 0) + outward * (pull + 1.55), DARK, M.Metal, { CastShadow = false, CanCollide = false })
					end
				end
			end
		end
		for z = z0 + 5, z1 - 2, 4 do
			column(V(x0 + 1.5, 0, z), V(1, 0, 0), 0)
			column(V(x1 - 1.5, 0, z), V(-1, 0, 0), 0)
		end
		for x = x0 + 5, x1 - 4, 4 do
			column(V(x, 0, z1 - 1.5), V(0, 0, -1), 0)
			column(V(x, 0, z0 + 1.5), V(0, 0, 1), if x < 13 then 11 else 0)
		end
		local center = V(20, 0, 132)
		local source = furniture.Chair_01
		local base = CFrame.new(source:GetPivot().Position.X, 0, source:GetPivot().Position.Z)
		local offset = base:ToObjectSpace(source:GetPivot())
		local function chair(cframe: CFrame)
			local copy = source:Clone()
			copy:PivotTo(cframe * offset)
			copy.Parent = g
		end
		for index = 1, 11 do -- twelve places, one is missing
			local angle = index / 12 * math.pi * 2
			local place = center + V(math.cos(angle), 0, math.sin(angle)) * 9
			chair(CFrame.lookAt(place, center))
		end
		chair(CFrame.new(center))
		light("Records_Light_01", CFrame.new(20, 13, 132))
		part(g, "LampCord", V(0.15, height - 13, 0.15), V(20, (height + 13) / 2, 132), DARK, nil, { CanCollide = false, CastShadow = false })
		for _, y in { 26, 44, 60 } do -- faint light further up, so the height can be felt
			local lamp = part(g, "ShaftLight", V(0.4, 0.4, 0.4), V(20.6, y, 132), C3(200, 170, 100), M.Neon, { CanCollide = false, CastShadow = false })
			local pointLight = Instance.new("PointLight")
			pointLight.Color = lamp.Color
			pointLight.Range = 28
			pointLight.Brightness = 0.7
			pointLight.Parent = lamp
		end
		battery(7, V(20, 2.6, 132))
		patrol(23, V(9, 1, 121))
	end

	-- 5. CLOCK WALL. Every clock at the end of the north corridor agrees, except one.
	do
		local g = group("ClockWall")
		for row = 0, 6 do
			for columnIndex = 0, 4 do
				local clock = furniture.WallClock:Clone()
				clock.Size = V(2, 0.9, 0.2)
				clock.CFrame = CFrame.new(159.3, 2.6 + row * 1.25, 33.6 + columnIndex * 2.2) * CFrame.Angles(0, math.rad(-90), 0) * furniture.WallClock.CFrame.Rotation
				clock.Parent = g
				local label = clock:FindFirstChildWhichIsA("TextLabel", true) :: TextLabel
				label.TextScaled = true
				if row == 3 and columnIndex == 3 then
					label.Text = "3:08"
				end
			end
		end
	end
end
