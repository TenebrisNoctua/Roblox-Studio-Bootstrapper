const process = require("@Noctua/process")

const ClientVersionInfo = require("@Backend/classes/ClientVersionInfo")
const StudioDeployLogs = require("@Backend/classes/StudioDeployLogs")
const StateManager = require("@Backend/managers/StateManager")

const Http = require("@Backend/tools/Http")
const Json = require("@Backend/tools/Json")

const REPO_OWNER = "TenebrisNoctua"
const REPO_NAME = "Roblox-Studio-Bootstrapper"
const LATEST_RELEASE_URL = `https://api.github.com/repos/{REPO_OWNER}/{REPO_NAME}/releases/latest`

local Manager = {
	ReleaseTag = "v2026.12.27",
	BaseConfigUrl = `https://raw.githubusercontent.com/MaximumADHD/Roblox-Studio-Mod-Manager/main/Config/`,
	AllowUnsupportedVersions = false
}

--// Types

export type DeployVersion = {
	Id: string,
	Text: string,
	Unsupported: boolean,
}

export type VersionHistory = {
	Versions: { DeployVersion },
	TargetVersion: string,
	AllowTargetSelection: boolean,
	ChannelValid: boolean
}

--// Local Functions

-- The logs newest first, as the Target Version box lists them
local function sortedVersions(logs: { any }): { DeployVersion }
	local ordered = table.clone(logs)
	table.sort(ordered, function(a, b)
		return a.CommitId > b.CommitId
	end)

	local versions = {}
	for _, log in ordered do
		table.insert(versions, {
			Id = log.VersionId,
			Text = tostring(log),
			Unsupported = log.Unsupported
		})
	end
	return versions
end

--// Module Functions

function Manager.isDefaultChannel(channelName: string): boolean
	local name = string.lower(channelName)
	return name == "live" or name == "zbeta"
end

function Manager.fetchVersionHistory(channelName: string, channelToken: string): VersionHistory
	local state = StateManager.get()
	local deployLogs = StudioDeployLogs.get(Manager.AllowUnsupportedVersions, channelName, channelToken)

	if deployLogs.ChannelValid then
		if channelName ~= "" then
			state.ChannelData.ChannelName = channelName
		end
		if channelToken ~= "" then
			state.ChannelData.ChannelToken = channelToken
		end
	else
		state.ChannelData.ChannelName = "LIVE"
		state.ChannelData.ChannelToken = ""
	end

	return {
		Versions = if deployLogs:HasHistory() then sortedVersions(deployLogs.CurrentLogs) else {},
		TargetVersion = state.TargetVersion,
		AllowTargetSelection = deployLogs:HasHistory() and Manager.isDefaultChannel(deployLogs.ChannelName),
		ChannelValid = deployLogs.ChannelValid
	}
end

function Manager.setTargetVersion(versionId: string)
	StateManager.get().TargetVersion = versionId
end

--[[
	The newest version of the saved channel.
	Returns its guid.
]]
function Manager.getCurrentVersion(): string
	local state = StateManager.get()
	local channelData = state.ChannelData
	local logData = StudioDeployLogs.get(Manager.AllowUnsupportedVersions, channelData.ChannelName, channelData.ChannelToken)

	local build = logData:Latest()
	if not build then return "" end

	state.VersionData.LatestGuid_x64 = build.VersionGuid
	return build.VersionGuid
end

--[[
	The target version's info, "" for the newest version of the saved channel.
]]
function Manager.getVersionInfo(targetVersion: string): ClientVersionInfo.ClientVersionInfo
	if targetVersion ~= "" then
		local logData = StudioDeployLogs.get()
		for _, log in logData.CurrentLogs do
			if log.VersionId ~= targetVersion then continue end
			return ClientVersionInfo.fromLog(log)
		end
	end

	local state = StateManager.get()
	local channelData = state.ChannelData
	local logData = StudioDeployLogs.get(Manager.AllowUnsupportedVersions, channelData.ChannelName, channelData.ChannelToken)

	local build = logData:Latest()
	if not build then
		error("Could not find a version of Roblox Studio to install", 0)
	end

	state.VersionData.LatestGuid_x64 = build.VersionGuid
	return ClientVersionInfo.new(build.VersionId, build.VersionGuid, logData.ChannelName)
end

function Manager.openReleasePage(releaseTag: string)
	process.open(`https://www.github.com/{REPO_OWNER}/{REPO_NAME}/releases/tag/{releaseTag}`)
end

function Manager.getInstalledVersion(): string
	return StateManager.get().VersionData.VersionGuid
end

--[[
	The latest published release's tag on GitHub
--]]
function Manager.fetchLatestReleaseTag(): string?
	local ok, result = pcall(function()
		return Json.decode(Http.get(LATEST_RELEASE_URL, {
			["User-Agent"] = REPO_NAME,
			Accept = "application/vnd.github+json"
		})).tag_name
	end)

	if not ok or type(result) ~= "string" then
		print(`[VersionManager] Couldn't fetch the latest release: {result}`)
		return nil
	end
	return result
end

function Manager.returnCallbacks()
	return {
		App = {
			GetReleaseTag = function(): string
				return Manager.ReleaseTag
			end
		},
		Main = {
			FetchLatestReleaseTag = Manager.fetchLatestReleaseTag,
			OpenReleasePage = Manager.openReleasePage,
			FetchVersionHistory = Manager.fetchVersionHistory,
			SetTargetVersion = Manager.setTargetVersion,
			GetCurrentVersion = Manager.getCurrentVersion
		},
		Bootstrap = {
			GetInstalledVersion = Manager.getInstalledVersion
		}
	}
end

return Manager
