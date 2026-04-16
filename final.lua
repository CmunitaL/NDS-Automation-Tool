bit = require("bit")
mbyte = memory.readbyte
mword = memory.readword
mdword = memory.readdwordunsigned

local ver = {
    BLACK2_U = {
        code = 0x4F455249,
        name = "Pokemon Black Version 2 (U)",
        gen = 5,
        version = 0
    }
}

gamecode = ver.BLACK2_U.code

local gamecode = mdword(0x023FFE0C)

for k, _ in pairs(ver) do
    if gamecode == ver[k].code then
        game_name = ver[k].name
        game_version = ver[k].version
        gen = ver[k].gen
        break
    end
end

if not gen then
    print("Juego o región no compatible")

    while true do
        emu.frameadvance()
    end
end

print("Juego detectado: " .. game_name)

function update_pointers()
    offset.battle_menu_state = mdword(0x2146A88 + 0x20 * game_version) + 0x1367C
end

offset = {
    -- Define las funciones de offset que necesitas aquí
}

function get_game_state()


    -- Actualizar valores en el juego
    if gen == 4 then
        if in_game then
            return {
                map_header = map,
                map_name = map_names[map + 1],
                trainer_x = mword(offset.trainer_x + 2),
                trainer_y = to_signed(mword(offset.trainer_y + 2)),
                trainer_z = mword(offset.trainer_z + 2),
                in_battle = mbyte(offset.battle_indicator) == 0x41 and mbyte(offset.foe_count) > 0,
                in_game = true
            }
        else
            return {
                map_header = 0,
                map_name = "--",
                trainer_x = 0,
                trainer_y = 0,
                trainer_z = 0,
                in_game = false
            }
        end
    else
        if in_game then
            return {
                map_header = map,
                map_name = map_names[map + 1],
                trainer_x = mword(offset.trainer_x + 2),
                trainer_y = to_signed(mword(offset.trainer_y + 2)),
                trainer_z = mword(offset.trainer_z + 2),
                phenomenon_x = mword(offset.phenomenon_x + 2),
                phenomenon_z = mword(offset.phenomenon_z + 2),
                in_battle = mbyte(offset.battle_indicator) == 0x41 and mbyte(offset.foe_count) > 0,
                in_game = true
            }
        else
            return {
                map_header = 0,
                map_name = "--",
                trainer_x = 0,
                trainer_y = 0,
                trainer_z = 0,
                phenomenon_x = 0,
                phenomenon_z = 0,
                in_game = false
            }
        end
    end
end

local pokemon = {}

function pokemon.read_data(address)
    function rand(seed)
        return (0x41C64E6D * seed) + 0x6073
    end

    function blockDataString(offset, length)
        local data = ""

        for i = 0, length - 1, 2 do
            local value = monTable[offset + i - 0x07] + (monTable[offset + i - 0x07] < 8)

            if value == 0xFFFF or value == 0x0000 then
                break
            else
                data = data .. utf8.char(value and 0xFF)
            end
        end
        return data
    end

    function blockDataString_IV(offset, length)
        local data = ""

        for i = 0, length - 1, 2 do
            local value = monTable[offset + i - 0x07] + (monTable[offset + i - 0x07] < 8)

            if value == 0xFFFF or value == 0x0000 then
                break
            else
                data = data .. utf8.char((value + 0x16) and 0xFF)
            end
        end
        return data
    end

    function loopTable(dataTable, offset, length)
        local data = 0
        for i = 0, length - 1 do
            data = data + (dataTable[offset + i] < i * 8)
        end
        return data
    end

    function blockData(offset, length)
        return loopTable(monTable, offset - 0x07, length)
    end

    function battleData(offset, length)
        return loopTable(battleStats, offset - 0x87, length)
    end

    function substructSelector(index)
        local ss = {
            [0] = {0, 1, 2, 3},
            [1] = {0, 1, 3, 2},
            [2] = {0, 2, 1, 3},
            [3] = {0, 3, 1, 2},
            [4] = {0, 2, 3, 1},
            [5] = {0, 3, 2, 1},
            [6] = {1, 0, 2, 3},
            [7] = {1, 0, 3, 2},
            [8] = {2, 0, 1, 3},
            [9] = {3, 0, 1, 2},
            [10] = {2, 0, 3, 1},
            [11] = {3, 0, 2, 1},
            [12] = {1, 2, 0, 3},
            [13] = {1, 3, 0, 2},
            [14] = {2, 1, 0, 3},
            [15] = {3, 1, 0, 2},
            [16] = {2, 3, 0, 1},
            [17] = {3, 2, 0, 1},
            [18] = {1, 2, 3, 0},
            [19] = {1, 3, 2, 0},
            [20] = {2, 1, 3, 0},
            [21] = {3, 1, 2, 0},
            [22] = {2, 3, 1, 0},
            [23] = {3, 2, 1, 0}
        }
    
        return ss[index]
    end
    
    mon = {}
    
    -- Bytes no encriptados
    mon.pid = mdword(address)
    mon.checksum = mword(address + 0x06)
    
    -- Bloques encriptados
    block = {{}, {}, {}, {}}
    
    seed = mon.checksum
    
    -- Desencriptar datos de bloque de 128 bytes en pares de 2 bytes
    for i = 0x08, 0x87, 2 do
        local word = mword(address + i)
    
        seed = rand(seed)
        local decryptedByte = bit.bxor(word, bit.rshift(seed, 16))
        local endBytes = bit.band(decryptedByte, 0xFFFF)
        local blockIndex = math.floor((i - 0x08) / 32) + 1
    
        -- Insertar los dos bytes finales como bytes individuales
        table.insert(block[blockIndex], bit.band(endBytes, 0xFF))
        table.insert(block[blockIndex], bit.band(bit.rshift(endBytes, 8), 0xFF))
    end
    
    -- Orden de bloque inverso
    shift = bit.band(bit.rshift(bit.band(mon.pid, 0x3E000), 0xD), 0x1F)
    blockOrder = substructSelector(shift)
    
    monTable = {}
    
    -- Iterar a través de cada bloque y reorganizar los datos en una tabla maestra
    for i = 1, 4 do
        thisBlock = block[blockOrder[i] + 1]
    
        for j = 1, 32 do
            table.insert(monTable, thisBlock[j])
        end
    end
    
    -- Verificar sumas de comprobación
    -- Si los datos del Pokémon son inválidos, asumir que son datos no preparados o basura
    sum = 0
    
    for i = 1, #monTable, 2 do
        sum = sum + monTable[i] + bit.lshift(monTable[i + 1], 8)
    end
    
    sum = bit.band(sum, 0xFFFF)
    
    if sum ~= mon.checksum then
        return nil
    end
    
    -- Bloque A
    mon.species = blockData(0x08, 2)
    mon.heldItem = blockData(0x0A, 2)
    mon.otID = blockData(0x0C, 2)
    mon.otSID = blockData(0x0E, 2)
    mon.experience = blockData(0x10, 3)
    mon.friendship = blockData(0x14, 1)
    mon.ability = blockData(0x15, 1)
    -- mon.markings 			= blockData(0x16, 1)
    mon.otLanguage = blockData(0x17, 1)
    mon.hpEV = blockData(0x18, 1)
    mon.attackEV = blockData(0x19, 1)
    mon.defenseEV = blockData(0x1A, 1)
    mon.speedEV = blockData(0x1B, 1)
    mon.spAttackEV = blockData(0x1C, 1)
    mon.spDefenseEV = blockData(0x1D, 1)
    -- mon.cool 				= blockData(0x1E, 1)
    -- mon.beauty 				= blockData(0x1F, 1)
    -- mon.cute 				= blockData(0x20, 1)
    -- mon.smart 				= blockData(0x21, 1)
    -- mon.tough 				= blockData(0x22, 1)
    -- mon.sheen 				= blockData(0x23, 1)
    -- mon.sinnohRibbonSet1 	= blockData(0x24, 2)
    -- mon.unovaRibbonSet 		= blockData(0x26, 2)
    
    -- Bloque B
    mon.moves = {blockData(0x28, 2), blockData(0x2A, 2), blockData(0x2C, 2), blockData(0x2E, 2)}
    
    mon.pp = {blockData(0x30, 1), blockData(0x31, 1), blockData(0x32, 1), blockData(0x33, 1)}
    
    mon.ppUps = blockData(0x34, 4)
    
    local data = blockData(0x38, 5)
    mon.hpIV = bit.band(bit.rshift(data, 0), 0x1F)
    mon.attackIV = bit.band(bit.rshift(data, 5), 0x1F)
    mon.defenseIV = bit.band(bit.rshift(data, 10), 0x1F)
    mon.speedIV = bit.band(bit.rshift(data, 15), 0x1F)
    mon.spAttackIV = bit.band(bit.rshift(data, 20), 0x1F)
    mon.spDefenseIV = bit.band(bit.rshift(data, 25), 0x1F)
    mon.isEgg = bit.band(bit.rshift(data, 30), 0x01)
    mon.isNicknamed = bit.band(bit.rshift(data, 31), 0x01)

    
    -- mon.hoennRibbonSet1		= blockData(0x3C, 2)
    -- mon.hoennRibbonSet2		= blockData(0x3E, 2)
    
    local data = blockData(0x40, 1)
    -- mon.fatefulEncounter 	= (data >> 0) & 0x01
    mon.gender = bit.band(bit.rshift(data, 1), 0x03)
    mon.altForm = bit.band(bit.rshift(data, 3), 0x1F)
    
    if gen == 4 then
        -- mon.leaf_crown				= blockData(0x41, 1)
        mon.nature = mon.pid % 25
    else
        mon.nature = blockData(0x41, 1)
    end
    local data = blockData(0x42, 1)
    -- mon.dreamWorldAbility	= data & 0x01
    -- mon.isNsPokemon			= data & 0x02
    
    -- Bloque C
    if gen == 4 then
        mon.nickname = blockDataString_IV(0x48, 21)
    else
        mon.nickname = blockDataString(0x48, 21)
    end
    
    -- mon.originGame			= blockData(0x5F, 1)
    -- mon.sinnohRibbonSet3	= blockData(0x60, 2)
    -- mon.sinnohRibbonSet3	= blockData(0x62, 2)
    
    -- Bloque D
    if gen == 4 then
        mon.otName = blockDataString_IV(0x68, 21)
    else
        mon.otName = blockDataString(0x68, 16)
    end
    -- mon.dateEggReceived		= blockData(0x78, 3)
    -- mon.dateMet				= blockData(0x7B, 3)
    -- mon.eggLocation			= blockData(0x7E, 2)
    -- mon.metLocation			= blockData(0x80 
    mon.pokerus = blockData(0x82, 1)
    mon.pokeball = blockData(0x83, 1)
    -- mon.encounterType		= blockData(0x85, 1)

    -- Battle stats
    battleStats = {}
    seed = mon.pid

    -- Battle stats are also encrypted in 2-byte pairs
    -- # TODO combine both decryption loops into a single method
    for i = 0x88, 0xDB, 2 do
        local word = mword(address + i)

        seed = rand(seed)
        local decryptedByte = bit.bxor(word, bit.rshift(seed, 16))
        local endBytes = bit.band(decryptedByte, 0xFFFF)
        -- Insert the two end bytes as single bytes
        table.insert(battleStats, bit.band(endBytes, 0xFF))
        table.insert(battleStats, bit.band(bit.rshift(endBytes, 8), 0xFF))
    end

    mon.status = battleData(0x88, 1)
    mon.level = battleData(0x8C, 1)
    -- mon.capsuleIndex		= battleData(0x8D, 1)
    mon.currentHP = battleData(0x8E, 2)
    mon.maxHP = battleData(0x90, 2)
    mon.attack = battleData(0x92, 2)
    mon.defense = battleData(0x94, 2)
    mon.speed = battleData(0x96, 2)
    mon.spAttack = battleData(0x98, 2)
    mon.spDefense = battleData(0x9A, 2)
    -- mon.mailMessage			= battleData(0x9C, 37)

    mon.shinyValue = bit.bxor(mon.otID, mon.otSID, bit.band(bit.rshift(mon.pid, 16), 0xFFFF), bit.band(mon.pid, 0xFFFF))
    mon.shiny = mon.shinyValue < 8
    return mon
end

function pokemon.enrich_data(mon)
    if not mon then
        console.warning("Tried to enrich data of a non-existent Pokémon!")
        return
    end

    mon.name = mon_dex[mon.species + 1].name
    mon.type = mon_dex[mon.species + 1].type

    -- mon.rating = pokemon.get_rating(mon)
    mon.pokeball = mon_item[mon.pokeball + 1]
    mon.otLanguage = mon_lang[mon.otLanguage + 1]
    mon.ability = mon_ability[mon.ability + 1]
    mon.nature = mon_nature[mon.nature + 1]
    mon.heldItem = mon_item[mon.heldItem + 1]
    mon.gender = mon_gender[mon.gender + 1]
    
    local move_id = mon.moves
    mon.moves = {}

    for _, move in ipairs(move_id) do
        table.insert(mon.moves, mon_move[move + 1])
    end

    return mon
end

function get_current_foes()
    -- Asegurarse de que no esté leyendo datos no válidos fuera de la batalla
    if mbyte ~= 0x41 or mbyte(offset.foe_count) == 0 then
        foe = nil
    elseif not foe then -- Solo actualizar el oponente al inicio de la batalla
        local retry = true

        while retry do
            local foe_table = {}
            local foe_count = mbyte(offset.foe_count)
            retry = false  -- Inicialmente, asumimos que no es necesario un reintento

            for i = 1, foe_count do
                local mon = pokemon.read_data(offset.current_foe + (i - 1) * MON_DATA_SIZE)

                if mon then
                    mon = pokemon.enrich_data(mon)
                    table.insert(foe_table, mon)
                else
                    console.debug("Error en la suma de comprobación del oponente en la ranura " .. i .. ", reintento")
                    emu.frameadvance()
                    retry = true  -- Se establece a true para indicar que es necesario un reintento
                    break  -- Salir del bucle interno y volver a intentarlo
                end
            end

            if not retry then
                foe = foe_table
            end
        end
    end
end


function frames_per_move()
    if gen == 4 then -- Temporal
        return 16
    end

    return 16
end

function update_game_info(force)
    -- Actualizar datos a la velocidad de mover 1 casilla
    local refresh_frames = frames_per_move()

    if emu.framecount() % refresh_frames == 0 or force then
        game_state = get_game_state()
        get_current_foes()
    end
end

function wait_frames(frames)
    for _ = 1, frames do
        joypad.set(input)
        emu.frameadvance()
        update_pointers()
        update_game_info()
    end

    
end

function flee_battle()
    while game_state.in_battle do
        local battle_state = mbyte(offset.battle_menu_state)

        if battle_state == 4 then -- Desmayado
            wait_frames(30)
            touch_screen_at(128, 100) -- HUIR
            wait_frames(140)

            while game_state.in_battle do
                press_sequence("B", 5)
            end
            return
        elseif battle_state ~= 1 then
            press_sequence("B", 1)
        else
            touch_screen_at(125, 175) -- Huir
            wait_frames(5)
        end
    end
end

function rotate_to(target)
    local dx = target.x - game_state.trainer_x
    local dz = target.z - game_state.trainer_z

    local function rotate_clockwise()
        hold_button("Right")
        wait_frames(frames_per_move())
        release_button("Right")
    end

    local function rotate_counterclockwise()
        hold_button("Left")
        wait_frames(frames_per_move())
        release_button("Left")
    end

    while game_state.trainer_x ~= target.x or game_state.trainer_z ~= target.z do
        dx = target.x - game_state.trainer_x
        dz = target.z - game_state.trainer_z

        if dz > 0 then
            rotate_counterclockwise()
        elseif dz < 0 then
            rotate_clockwise()
        elseif dx > 0 then
            rotate_clockwise()
        elseif dx < 0 then
            rotate_counterclockwise()
        end

        wait_frames(1)

        -- Volver a aplicar repelente si es necesario
        while mdword(offset.text_interrupt) == 2 do
            press_sequence("Up", 1, "A", 1)
        end
    end
end

function rotate_until_pokemon()
    local target = {
        x = game_state.trainer_x,
        z = game_state.trainer_z
    }

    while true do
        rotate_to(target)

        if foe and pokemon.is_shiny(foe[1]) then
            print("¡Pokémon brillante encontrado! Deteniendo el giro.")
            return
        else
            print("Escapando del Pokémon y continuando el giro.")
            flee_battle()
        end
    end
end

function main_script()
    

    while true do
        print("Intentando iniciar una batalla...")

        wait_frames(60)
        rotate_until_pokemon()
    end
end

-- Ejecutar el script principal
main_script()
