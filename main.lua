local CommandChain = RegisterMod('CommandChain',1)
local json = require('json')
CommandChain.Version = 1.1
Isaac.ConsoleOutput('CommandChain v' .. CommandChain.Version .. ' - Keye3Tuido\n')

local Process = {
    Data={},
    Split = function(self, str)
        local result = {}
        for cmd in str:gmatch('%s*([^$]*)%s*%$') do
            if cmd ~= '' then
                table.insert(result, cmd)
            end
        end
        return result
    end,
    GetCommand = function(self, input)
        local signal,str1,str2 = input:match("^%s*([@#])(%S+)(.*)$")
        if not signal or not str1 then return end
        local firstChar = str1:sub(1, 1)
        str2 = str2:match('^%s*(.*)%s*$')

        if signal == '@' then
            if firstChar == '@' then            -- Run
                Isaac.ConsoleOutput('Run: @' .. str1:sub(2) .. '\n')
                return self:Run(str1:sub(2))
            elseif firstChar == '+' then        -- Add
                Isaac.ConsoleOutput('Add: @' .. str1:sub(2) .. ' ' .. str2 .. '\n')
                return self:Add(str1:sub(2), self:Split(str2..'$'))
            elseif firstChar == '*' then        -- Add Command With '$'
                Isaac.ConsoleOutput('Add: @' .. str1:sub(2) .. ' ' .. str2 .. '\n')
                return self:Add(str1:sub(2), {str2})
            elseif firstChar == '$' then        -- Clear
                Isaac.ConsoleOutput('All commands cleared.\n')
                self.Data = {}
                return
            elseif not str2 or str2 == '' then  -- Delete
                Isaac.ConsoleOutput('Delete: @' .. str1 .. '\n')
                return self:Delete(str1)
            else                                -- New
                Isaac.ConsoleOutput('New: @' .. str1 .. '\n')
                return self:New(str1, self:Split(str2..'$'))
            end
        elseif signal == '#' then
            if str1 == '>>' then        -- Load
                if CommandChain:HasData() then
                    local data=CommandChain:LoadData()
                    if data == '' then
                        data = '[]'
                    end
                    self.Data = json.decode(data)
                end
                self.Data = self.Data or {}
                Isaac.ConsoleOutput('Commands loaded:\n')
                for group, _ in pairs(self.Data) do
                    Isaac.ConsoleOutput('@' .. group .. '\n')
                end
                return
            elseif str1 == '<<' then    -- Save
                CommandChain:SaveData(json.encode(self.Data))
                Isaac.ConsoleOutput('Commands saved.\n')
                return
            else                        -- Content
                Isaac.ConsoleOutput(self:Content(str1:sub(1)))
                return
            end
        end
    end,
    Execute = function(self, cmd)
        Isaac.ExecuteCommand(cmd)
        Isaac.ConsoleOutput('Executed: ' .. cmd .. '\n')
    end,
    Content = function(self, group)
        local content = '@'..group..':\n'
        if self.Data[group] then
            content = content .. table.concat(self.Data[group], '\n')
        end
        return content .. '\n'
    end,
    Run = function(self, group)
        if self.Data[group] then
            for _, cmd in ipairs(self.Data[group]) do
                self:Execute(cmd)
            end
        end
    end,
    Delete = function(self, group)
        self.Data[group] = nil
    end,
    New = function(self, group, cmds)
        self.Data[group] = cmds
    end,
    Add = function(self, group, cmds)
        if not self.Data[group] then
            return self:New(group, cmds)
        end
        for _, cmd in ipairs(cmds) do
            table.insert(self.Data[group], #self.Data[group] + 1, cmd)
        end
    end,
}

function CommandChain:OnExecuteCommand(arg1, arg2)
    if arg1:sub(1, 1) == '@' or arg1:sub(1, 1) == '#' then
        Process:GetCommand(arg1 .. ' ' .. arg2)
        return true
    end
end

CommandChain:AddCallback(ModCallbacks.MC_EXECUTE_CMD, CommandChain.OnExecuteCommand)
