---@diagnostic disable: duplicate-set-field
if GetResourceState("ox_target") == 'missing' then return end

local ox_target <const> = exports.ox_target

--- Adds target interaction options to a local (non-networked) entity.
---@param entity number The entity handle.
---@param options table Array of target options (name, icon, label, distance, onSelect).
---@return nil
function Modules.Client.Target.AddLocalEntity(entity, options)
    ox_target:addLocalEntity(entity, options)
end

--- Removes every target interaction option of a local entity.
---@param entity number The entity handle.
---@return nil
function Modules.Client.Target.RemoveLocalEntity(entity)
    ox_target:removeLocalEntity(entity)
end
