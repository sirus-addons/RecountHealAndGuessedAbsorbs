--[[
  Name: Recount heal and Guessed Absorbs Module
  Author: Extrêm
]]

if not Recount then return end --  Forget about this if no Recount is present

local Recount = Recount

local Rhga = LibStub("AceAddon-3.0"):NewAddon("RecountHealAndGuessedAbsorbs", "AceEvent-3.0", "AceTimer-3.0","AceConsole-3.0")
Rhga.Version = tonumber(string.sub("$Revision: 17 $", 12, -3))

local RL = LibStub("AceLocale-3.0"):GetLocale("Recount")
local L = LibStub("AceLocale-3.0"):GetLocale("RecountHealAndGuessedAbsorbs")
local DetailTitles={}
DetailTitles.GuessedAbsorbed={
	TopNames = RL["Ability Name"],
	TopCount = RL["Count"],
	TopAmount = RL["Absorbed"],
	BotNames = "",
	BotMin = RL["Min"],
	BotAvg = RL["Avg"],
	BotMax = RL["Max"],
	BotAmount = RL["Count"]
}

DetailTitles.ShieldedWho={
	TopNames = RL["Player/Mob Name"],
	TopCount = "",
	TopAmount = RL["Count"],
	BotNames = RL["Ability Name"],
	BotMin = "",
	BotAvg = "",
	BotMax = "",
	BotAmount = RL["Count"]
}

local function GetHealAndAbsorb(data, fight)
	local selection = Recount.db.profile.CurDataSet
	if Recount.db.profile.MergeAbsorbs then
		return Recount:MergedPetHealingDPS(data, selection)
	end
	local total = (fight.Healing or 0) + (fight.Absorbs or 0)
	local duration = fight.ActiveTime or 0
	if Recount.db.profile.MergePets and data.Pet then
		for _, name in pairs(data.Pet) do
			local pet = Recount.db2.combatants[name]
			local stats = pet and pet.Fights and pet.Fights[selection]
			if stats then
				local amount = (stats.Healing or 0) + (stats.Absorbs or 0)
				if amount > 0 then
					total = total + amount
					duration = math.max(duration, stats.ActiveTime or 0)
				end
			end
		end
	end
	return total, duration > 0 and total / duration or 0
end

local function GetHealAndAbsorbTable(fight)
	if not fight.Absorbed then return fight.Heals end
	if not fight.Heals then return fight.Absorbed end
	local merged = {}
	for spell, heal in pairs(fight.Heals) do
		merged[spell] = heal
	end
	for spell, shield in pairs(fight.Absorbed) do
		local heal = merged[spell]
		if not heal then
			merged[spell] = shield
		else
			local details = {}
			local previous = heal.Details and heal.Details.Absorb
			for kind, values in pairs(heal.Details or {}) do
				if kind ~= "Absorb" then details[kind] = values end
			end
			local absorb = {amount = shield.amount, count = shield.count}
			for _, values in pairs(shield.Details or {}) do
				if values.min then absorb.min = math.min(absorb.min or values.min, values.min) end
				if values.max then absorb.max = math.max(absorb.max or values.max, values.max) end
			end
			details.Absorb = absorb
			merged[spell] = {
				amount = (heal.amount or 0) + (shield.amount or 0) - (previous and previous.amount or 0),
				count = (heal.count or 0) + (shield.count or 0) - (previous and previous.count or 0),
				Details = details,
			}
		end
	end
	return merged
end

-- The data on the panel
function Rhga:DataModesHealAndGuessedAbsorbs(data, num)
	if not data or not data.Fights or not data.Fights[Recount.db.profile.CurDataSet] then return 0, 0 end
	local fight = data.Fights[Recount.db.profile.CurDataSet]
	local healing, hps = GetHealAndAbsorb(data, fight)
	if num==1 then
		return healing, hps
	else
		return healing, {{GetHealAndAbsorbTable(fight),L["Heal & absorb"],DetailTitles.GuessedAbsorbed},{fight.ShieldedWho," "..L["Shielded Who"],DetailTitles.ShieldedWho}}
	end
end


-- On over function
function Rhga:TooltipFuncsHealGuessedAbsorbs(name,data)
	if not data or not data.Fights or not data.Fights[Recount.db.profile.CurDataSet] then return end
	GameTooltip:ClearLines()
	GameTooltip:AddLine(name)
	Recount:AddSortedTooltipData(RL["Top 3"].." "..L["Heal & absorb"],GetHealAndAbsorbTable(data.Fights[Recount.db.profile.CurDataSet]),3)
end

-- Add the panel to recount
Recount:AddModeTooltip(L["Heal & absorb"],Rhga.DataModesHealAndGuessedAbsorbs,Rhga.TooltipFuncsHealGuessedAbsorbs,nil,nil,nil,nil)
