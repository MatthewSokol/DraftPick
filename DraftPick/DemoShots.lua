-- Draft Pick, dev only: /draft demo shots hides the DEMO markers and the tour panel for listing
-- screenshots (/draft demo next still steps). Loaded from the TOC's #@do-not-package@ block, so
-- packaged builds don't have it: package.ps1 leaves it out and tools/check-zip.js fails if it
-- ships. Players never see a demo without its marker.
local _, ns = ...

function ns.DemoShotsToggle()
    ns.demoShots = not ns.demoShots
    ns.RefreshDemoMarks()
    if DraftPickTour and ns.IsDemo() then DraftPickTour:SetShown(not ns.demoShots) end
    ns.Print("screenshot mode " .. (ns.demoShots and "on: DEMO markers and the tour panel hidden." or "off: DEMO markers back."))
end
