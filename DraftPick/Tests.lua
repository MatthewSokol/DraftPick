-- Draft Pick: self-test (/draft test). Checks the demo's guard and settings swap and the What's
-- new highlights. It invites, whispers and saves nothing: the swap it tries is put back at once.
-- tools/check-demo.js checks the same rules offline, before every build.
local _, ns = ...

function ns.RunTests()
    local failed, passed = {}, 0
    local function Eq(label, got, want)
        if got == want then passed = passed + 1
        else failed[#failed + 1] = label .. ": got " .. tostring(got) .. ", want " .. tostring(want) end
    end

    -- The demo guard and swap (skipped while the tour runs: it would end it).
    if ns.IsDemo() then
        ns.Print("self-test: end the tour first (/draft demo off) to test the demo guard.")
    else
        local db, char, whispers = DraftPickDB, DraftPickCharDB, ns.whispers
        Eq("demo off: the guard lets actions run", ns.DemoBlocks(nil, true), false)
        ns.DemoStart()
        local on, blocks, copy = ns.IsDemo(), ns.DemoBlocks(nil, true), DraftPickDB
        DraftPickDB.selfTestWrite = true
        local featuresOn = ns.Feature("blocks") and ns.Feature("goals") and ns.Feature("musthaves")
        -- No demo tooltip holds a real item: each made-up goal's tooltip, drawn into a fake
        -- tooltip, only gets text (no SetHyperlink, SetItemByID or SetBagItem), and no goal has a link.
        local goals, itemCalls, linked = ns.MyGoals(ns.GoalDungeon()), 0, 0
        local fake = setmetatable({}, { __index = function(_, method)
            return function() if method == "SetHyperlink" or method == "SetItemByID" or method == "SetBagItem" then itemCalls = itemCalls + 1 end end
        end })
        for _, item in ipairs(goals and goals.list or {}) do
            if item.link then linked = linked + 1 end
            ns.GoalItemTooltip(fake, item)
        end
        ns.DemoStop()
        Eq("demo on: made-up goals to show", goals and #goals.list or 0, #ns.DEMO_GOAL_LOOT)
        Eq("demo on: no made-up goal holds a real item link", linked, 0)
        Eq("demo on: no demo tooltip shows a real item", itemCalls, 0)
        Eq("demo on", on, true)
        Eq("demo on: the guard refuses invites, whispers and messages", blocks, true)
        Eq("demo on: settings are an in-memory copy", copy ~= db, true)
        Eq("demo on: every Advanced feature shows", featuresOn and true or false, true)
        Eq("demo off: your settings are back", DraftPickDB == db and DraftPickCharDB == char, true)
        Eq("demo off: nothing written to your settings", db.selfTestWrite, nil)
        Eq("demo off: your whispers are back", ns.whispers == whispers, true)
        Eq("demo off: the guard lets actions run again", ns.DemoBlocks(nil, true), false)
    end

    -- The What's new highlights: X.Y.Z, newest first, short lines, none newer than this build.
    local prev
    for i, e in ipairs(ns.WhatsNew) do
        Eq("highlights " .. i .. " version is X.Y.Z", tostring(e.v):match("^%d+%.%d+%.%d+$") ~= nil, true)
        if prev then Eq(e.v .. " older than " .. prev, ns.VersionNewer(prev, e.v), true) end
        for j, line in ipairs(e) do Eq(e.v .. " line " .. j .. " fits 90 characters", #line <= 90, true) end
        prev = e.v
    end
    Eq("newest highlights not newer than this build", ns.VersionNewer(ns.WhatsNew[1].v, ns.RunningVersion()), false)
    Eq("1.10.0 newer than 1.9.0", ns.VersionNewer("1.10.0", "1.9.0"), true)
    Eq("same version not newer", ns.VersionNewer("1.4.0", "1.4.0"), false)

    for _, f in ipairs(failed) do ns.Print("|cffff4040FAIL|r " .. f) end
    ns.Print(("self-test: %d passed, %d failed.%s"):format(passed, #failed, #failed == 0 and " |cff33ff99All good.|r" or ""))
    return #failed == 0
end
